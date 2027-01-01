import Foundation

final class LocalModuleStore: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()
    private let writeQueue = DispatchQueue(label: "com.dukko.orbitpile.local-module-store", qos: .utility)
    private var cached: [String: [MediaItem]]?

    init(directoryURL: URL? = nil, filename: String = "orbitpile-module-libraries.json") {
        let baseDirectory = Self.resolveDirectory(directoryURL)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        self.fileURL = baseDirectory.appendingPathComponent(filename)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func loadItems(for moduleID: String) -> [MediaItem]? {
        lock.lock()
        defer { lock.unlock() }
        return readAllLocked()[moduleID]
    }

    func saveItems(_ items: [MediaItem], for moduleID: String) {
        lock.lock()
        var all = readAllLocked()
        all[moduleID] = items
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func removeModule(_ moduleID: String) {
        lock.lock()
        var all = readAllLocked()
        guard all.removeValue(forKey: moduleID) != nil else {
            lock.unlock()
            return
        }
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func flush() {
        writeQueue.sync {}
    }

    private func readAllLocked() -> [String: [MediaItem]] {
        if let cached { return cached }
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? decoder.decode([String: [MediaItem]].self, from: data)
        else {
            cached = [:]
            return [:]
        }
        cached = decoded
        return decoded
    }

    private func scheduleWrite(_ all: [String: [MediaItem]]) {
        let url = fileURL
        let encoder = self.encoder
        writeQueue.async {
            guard let data = try? encoder.encode(all) else { return }
            try? data.write(to: url, options: [.atomic])
        }
    }

    fileprivate static func resolveDirectory(_ override: URL?) -> URL {
        if let override { return override }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support.appendingPathComponent("OrbitPILE", isDirectory: true)
    }
}

final class ModuleDraftStore: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()
    private let writeQueue = DispatchQueue(label: "com.dukko.orbitpile.module-draft-store", qos: .utility)
    private var cached: [String: ModuleDraft]?

    init(directoryURL: URL? = nil, filename: String = "orbitpile-module-drafts.json") {
        let baseDirectory = LocalModuleStore.resolveDirectory(directoryURL)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        self.fileURL = baseDirectory.appendingPathComponent(filename)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func loadAll() -> [String: ModuleDraft] {
        lock.lock()
        defer { lock.unlock() }
        return readAllLocked()
    }

    func save(_ draft: ModuleDraft) {
        lock.lock()
        var all = readAllLocked()
        all[draft.id] = draft
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func remove(moduleID: String, itemID: String) {
        lock.lock()
        var all = readAllLocked()
        guard all.removeValue(forKey: ModuleDraft.key(moduleID: moduleID, itemID: itemID)) != nil else {
            lock.unlock()
            return
        }
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func removeAll(for moduleID: String) {
        lock.lock()
        var all = readAllLocked()
        let keysToRemove = all.filter { $0.value.moduleID == moduleID }.map(\.key)
        guard !keysToRemove.isEmpty else {
            lock.unlock()
            return
        }
        for key in keysToRemove {
            all.removeValue(forKey: key)
        }
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func flush() {
        writeQueue.sync {}
    }

    private func readAllLocked() -> [String: ModuleDraft] {
        if let cached { return cached }
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? decoder.decode([String: ModuleDraft].self, from: data)
        else {
            cached = [:]
            return [:]
        }
        cached = decoded
        return decoded
    }

    private func scheduleWrite(_ all: [String: ModuleDraft]) {
        let url = fileURL
        let encoder = self.encoder
        writeQueue.async {
            guard let data = try? encoder.encode(all) else { return }
            try? data.write(to: url, options: [.atomic])
        }
    }
}

final class LocalBreakdownStore: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()
    private let writeQueue = DispatchQueue(label: "com.dukko.orbitpile.breakdown-store", qos: .utility)
    private var cached: [String: ModuleRating]?

    init(directoryURL: URL? = nil, filename: String = "orbitpile-refract-breakdowns.json") {
        let baseDirectory = LocalModuleStore.resolveDirectory(directoryURL)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        self.fileURL = baseDirectory.appendingPathComponent(filename)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    static func key(moduleID: String, refractID: String) -> String {
        "\(moduleID)::\(refractID)"
    }

    func loadAll() -> [String: ModuleRating] {
        lock.lock()
        defer { lock.unlock() }
        return readAllLocked()
    }

    func save(_ rating: ModuleRating, moduleID: String, refractID: String) {
        lock.lock()
        var all = readAllLocked()
        all[Self.key(moduleID: moduleID, refractID: refractID)] = rating
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func remove(moduleID: String, refractID: String) {
        lock.lock()
        var all = readAllLocked()
        guard all.removeValue(forKey: Self.key(moduleID: moduleID, refractID: refractID)) != nil else {
            lock.unlock()
            return
        }
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func flush() {
        writeQueue.sync {}
    }

    private func readAllLocked() -> [String: ModuleRating] {
        if let cached { return cached }
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? decoder.decode([String: ModuleRating].self, from: data)
        else {
            cached = [:]
            return [:]
        }
        cached = decoded
        return decoded
    }

    private func scheduleWrite(_ all: [String: ModuleRating]) {
        let url = fileURL
        let encoder = self.encoder
        writeQueue.async {
            guard let data = try? encoder.encode(all) else { return }
            try? data.write(to: url, options: [.atomic])
        }
    }
}

final class LiveLibraryCache: @unchecked Sendable {
    static let defaultTTL: TimeInterval = 900

    struct Snapshot: Codable, Sendable {
        var bookOrbitBaseURL: String?
        var bookOrbitItems: [ReadingHistoryItem] = []
        var bookOrbitSyncedAt: Date?
        var refractUsername: String?
        var refractMovies: [MediaItem] = []
        var refractGames: [MediaItem] = []
        var refractSyncedAt: Date?
        var refractETag: String?
    }

    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()
    private let writeQueue = DispatchQueue(label: "com.dukko.orbitpile.live-cache", qos: .utility)
    private var cached: Snapshot?
    let ttlSeconds: TimeInterval

    init(
        directoryURL: URL? = nil,
        filename: String = "orbitpile-live-cache.json",
        ttlSeconds: TimeInterval = LiveLibraryCache.defaultTTL
    ) {
        let baseDirectory = LocalModuleStore.resolveDirectory(directoryURL)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        self.fileURL = baseDirectory.appendingPathComponent(filename)
        self.ttlSeconds = ttlSeconds

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func isFresh(_ date: Date?, ttl: TimeInterval? = nil, now: Date = Date()) -> Bool {
        guard let date else { return false }
        let limit = ttl ?? ttlSeconds
        return now.timeIntervalSince(date) < limit
    }

    func loadBookOrbit(baseURL: String) -> (items: [ReadingHistoryItem], syncedAt: Date)? {
        lock.lock()
        defer { lock.unlock() }
        let snapshot = readLocked()
        guard snapshot.bookOrbitBaseURL == baseURL, let syncedAt = snapshot.bookOrbitSyncedAt else {
            return nil
        }
        return (snapshot.bookOrbitItems, syncedAt)
    }

    func saveBookOrbit(items: [ReadingHistoryItem], baseURL: String, syncedAt: Date = Date()) {
        lock.lock()
        var snapshot = readLocked()
        snapshot.bookOrbitBaseURL = baseURL
        snapshot.bookOrbitItems = items
        snapshot.bookOrbitSyncedAt = syncedAt
        cached = snapshot
        let toWrite = snapshot
        lock.unlock()
        scheduleWrite(toWrite)
    }

    func clearBookOrbit() {
        lock.lock()
        var snapshot = readLocked()
        snapshot.bookOrbitBaseURL = nil
        snapshot.bookOrbitItems = []
        snapshot.bookOrbitSyncedAt = nil
        cached = snapshot
        let toWrite = snapshot
        lock.unlock()
        scheduleWrite(toWrite)
    }

    func loadRefract() -> (movies: [MediaItem], games: [MediaItem], syncedAt: Date, etag: String?)? {
        lock.lock()
        defer { lock.unlock() }
        let snapshot = readLocked()
        guard let syncedAt = snapshot.refractSyncedAt else {
            return nil
        }
        return (snapshot.refractMovies, snapshot.refractGames, syncedAt, snapshot.refractETag)
    }

    func saveRefract(
        movies: [MediaItem],
        games: [MediaItem],
        username: String?,
        syncedAt: Date = Date(),
        etag: String? = nil
    ) {
        lock.lock()
        var snapshot = readLocked()
        snapshot.refractUsername = username
        snapshot.refractMovies = movies
        snapshot.refractGames = games
        snapshot.refractSyncedAt = syncedAt
        snapshot.refractETag = etag
        cached = snapshot
        let toWrite = snapshot
        lock.unlock()
        scheduleWrite(toWrite)
    }

    func clearRefract() {
        lock.lock()
        var snapshot = readLocked()
        snapshot.refractUsername = nil
        snapshot.refractMovies = []
        snapshot.refractGames = []
        snapshot.refractSyncedAt = nil
        snapshot.refractETag = nil
        cached = snapshot
        let toWrite = snapshot
        lock.unlock()
        scheduleWrite(toWrite)
    }

    func flush() {
        writeQueue.sync {}
    }

    private func readLocked() -> Snapshot {
        if let cached { return cached }
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? decoder.decode(Snapshot.self, from: data)
        else {
            let empty = Snapshot()
            cached = empty
            return empty
        }
        cached = decoded
        return decoded
    }

    private func scheduleWrite(_ snapshot: Snapshot) {
        let url = fileURL
        let encoder = self.encoder
        writeQueue.async {
            guard let data = try? encoder.encode(snapshot) else { return }
            try? data.write(to: url, options: [.atomic])
        }
    }
}
