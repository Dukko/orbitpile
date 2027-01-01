import CryptoKit
import Foundation
import ImageIO
import UIKit

actor MediaArtworkLoader {
    static let shared = MediaArtworkLoader()

    private let cacheDirectory: URL
    private let lookupFileURL: URL
    private let memoryCache = NSCache<NSString, UIImage>()
    private var gameURLCache: [String: String] = [:]
    private var inFlight: [String: Task<UIImage?, Never>] = [:]
    private var lookupLoaded = false
    private var didSchedulePrune = false

    init(directoryURL: URL? = nil) {
        let base: URL
        if let directoryURL {
            base = directoryURL
        } else {
            let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            base = caches.appendingPathComponent("OrbitPILECovers", isDirectory: true)
        }
        self.cacheDirectory = base
        self.lookupFileURL = base.appendingPathComponent("game-artwork-urls.json")
        self.memoryCache.countLimit = 120
        self.memoryCache.totalCostLimit = 32 * 1024 * 1024
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    }

    static func decodeDownsampledImage(from data: Data, maxPixelSize: Int = 360) -> UIImage? {
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        if let source = CGImageSourceCreateWithData(data as CFData, sourceOptions as CFDictionary) {
            let thumbOptions: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            ]
            if let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) {
                return UIImage(cgImage: cgImage)
            }
        }
        return UIImage(data: data)
    }

    func loadBookOrbitCover(client: BookOrbitClient, bookId: Int, coverVersion: String?) async -> UIImage? {
        let key = "book|\(client.config.baseURL.absoluteString)|\(bookId)|\(coverVersion ?? "")"
        if let cached = cachedImage(for: key) {
            return cached
        }
        guard let request = client.coverRequest(bookId: bookId, coverVersion: coverVersion) else {
            return nil
        }
        return await fetchAndStore(request: request, key: key)
    }

    func loadCachedOrFetch(urlString: String, cacheKey: String) async -> UIImage? {
        if let cached = cachedImage(for: cacheKey) {
            return cached
        }
        if let existing = inFlight[cacheKey] {
            return await existing.value
        }
        guard let url = URL(string: urlString) else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let task = Task<UIImage?, Never> {
            await self.fetchAndStore(request: request, key: cacheKey)
        }
        inFlight[cacheKey] = task
        let image = await task.value
        inFlight[cacheKey] = nil
        return image
    }

    func loadMediaCover(for item: MediaItem) async -> UIImage? {
        if let urlString = item.coverImageURL, !urlString.isEmpty {
            return await loadCachedOrFetch(urlString: urlString, cacheKey: urlString)
        }
        if item.moduleID == VideoGamesModulePlugin.moduleID, item.refractID != nil {
            return await loadSteamGameCover(title: item.displayTitle)
        }
        return nil
    }

    // MARK: - Steam Game Artwork Lookup

    private struct SteamSearchResponse: Decodable {
        struct Item: Decodable {
            let id: Int
            let name: String
            let tinyImage: String?

            enum CodingKeys: String, CodingKey {
                case id, name
                case tinyImage = "tiny_image"
            }
        }

        let items: [Item]
    }

    private func loadSteamGameCover(title: String) async -> UIImage? {
        loadLookupIfNeeded()
        let normalizedKey = Self.normalizeTitle(title)
        guard !normalizedKey.isEmpty else { return nil }

        if let cachedURL = gameURLCache[normalizedKey] {
            guard !cachedURL.isEmpty else { return nil }
            return await loadCachedOrFetch(urlString: cachedURL, cacheKey: cachedURL)
        }

        let flightKey = "steam|\(normalizedKey)"
        if let existing = inFlight[flightKey] {
            return await existing.value
        }

        let task = Task<UIImage?, Never> {
            await self.resolveAndCacheSteamCover(title: title, normalizedKey: normalizedKey)
        }
        inFlight[flightKey] = task
        let image = await task.value
        inFlight[flightKey] = nil
        return image
    }

    private func resolveAndCacheSteamCover(title: String, normalizedKey: String) async -> UIImage? {
        var components = URLComponents(string: "https://store.steampowered.com/api/storesearch/")
        components?.queryItems = [
            URLQueryItem(name: "term", value: title),
            URLQueryItem(name: "l", value: "english"),
            URLQueryItem(name: "cc", value: "US"),
        ]
        guard let searchURL = components?.url else {
            return nil
        }

        var searchRequest = URLRequest(url: searchURL)
        searchRequest.timeoutInterval = 15

        guard let (data, response) = try? await URLSession.shared.data(for: searchRequest),
              let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let decoded = try? JSONDecoder().decode(SteamSearchResponse.self, from: data)
        else {
            // Do not negative-cache transient network/offline failures.
            return nil
        }

        guard !decoded.items.isEmpty else {
            gameURLCache[normalizedKey] = ""
            persistLookup()
            return nil
        }

        let best = decoded.items.first { Self.normalizeTitle($0.name) == normalizedKey }
            ?? decoded.items.first!

        var candidates = [
            "https://shared.fastly.steamstatic.com/store_item_assets/steam/apps/\(best.id)/library_600x900.jpg",
            "https://shared.fastly.steamstatic.com/store_item_assets/steam/apps/\(best.id)/header.jpg",
        ]
        if let tiny = best.tinyImage, !tiny.isEmpty {
            candidates.append(tiny)
        }

        for candidate in candidates {
            if let image = await loadCachedOrFetch(urlString: candidate, cacheKey: candidate) {
                gameURLCache[normalizedKey] = candidate
                persistLookup()
                return image
            }
        }

        gameURLCache[normalizedKey] = ""
        persistLookup()
        return nil
    }

    // MARK: - Memory & Disk Cache

    private func cachedImage(for key: String) -> UIImage? {
        scheduleDiskPruneIfNeeded()
        if let mem = memoryCache.object(forKey: key as NSString) {
            return mem
        }
        let path = fileURL(for: key)
        guard let data = try? Data(contentsOf: path),
              let image = Self.decodeDownsampledImage(from: data)
        else {
            return nil
        }
        storeInMemory(image, for: key)
        return image
    }

    private func fetchAndStore(request: URLRequest, key: String) async -> UIImage? {
        scheduleDiskPruneIfNeeded()
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let image = Self.decodeDownsampledImage(from: data)
            else {
                return nil
            }
            storeInMemory(image, for: key)
            try? data.write(to: fileURL(for: key), options: [.atomic])
            return image
        } catch {
            return nil
        }
    }

    private func storeInMemory(_ image: UIImage, for key: String) {
        let cost: Int
        if let cgImage = image.cgImage {
            cost = cgImage.bytesPerRow * cgImage.height
        } else {
            cost = Int(image.size.width * image.size.height * 4)
        }
        memoryCache.setObject(image, forKey: key as NSString, cost: cost)
    }

    private func scheduleDiskPruneIfNeeded() {
        guard !didSchedulePrune else { return }
        didSchedulePrune = true
        let dir = cacheDirectory
        Task.detached(priority: .utility) {
            let fm = FileManager.default
            guard let urls = try? fm.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ) else {
                return
            }
            let imageFiles = urls.filter { $0.pathExtension == "img" }
            guard imageFiles.count > 400 else { return }
            let sorted = imageFiles.sorted { lhs, rhs in
                let lDate = (try? lhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let rDate = (try? rhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return lDate < rDate
            }
            for victim in sorted.prefix(imageFiles.count - 300) {
                try? fm.removeItem(at: victim)
            }
        }
    }

    private func fileURL(for key: String) -> URL {
        let digest = SHA256.hash(data: Data(key.utf8))
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return cacheDirectory.appendingPathComponent("\(hex).img")
    }

    private func loadLookupIfNeeded() {
        guard !lookupLoaded else { return }
        lookupLoaded = true
        guard let data = try? Data(contentsOf: lookupFileURL),
              let parsed = try? JSONDecoder().decode([String: String].self, from: data)
        else {
            return
        }
        gameURLCache = parsed
    }

    private func persistLookup() {
        guard let data = try? JSONEncoder().encode(gameURLCache) else { return }
        try? data.write(to: lookupFileURL, options: [.atomic])
    }

    private static func normalizeTitle(_ title: String) -> String {
        let lowered = title.lowercased()
        let cleaned = lowered.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == " " }
        return String(String.UnicodeScalarView(cleaned))
            .split(separator: " ")
            .joined(separator: " ")
    }
}
