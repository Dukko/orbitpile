import Foundation

final class LocalModuleStore: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()

    init(directoryURL: URL? = nil, filename: String = "orbitpile-module-libraries.json") {
        let baseDirectory = Self.resolveDirectory(directoryURL)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        self.fileURL = baseDirectory.appendingPathComponent(filename)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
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
        defer { lock.unlock() }
        var all = readAllLocked()
        all[moduleID] = items
        writeAllLocked(all)
    }

    func removeModule(_ moduleID: String) {
        lock.lock()
        defer { lock.unlock() }
        var all = readAllLocked()
        guard all.removeValue(forKey: moduleID) != nil else { return }
        writeAllLocked(all)
    }

    private func readAllLocked() -> [String: [MediaItem]] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        return (try? decoder.decode([String: [MediaItem]].self, from: data)) ?? [:]
    }

    private func writeAllLocked(_ all: [String: [MediaItem]]) {
        guard let data = try? encoder.encode(all) else { return }
        try? data.write(to: fileURL, options: [.atomic])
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

    init(directoryURL: URL? = nil, filename: String = "orbitpile-module-drafts.json") {
        let baseDirectory = LocalModuleStore.resolveDirectory(directoryURL)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        self.fileURL = baseDirectory.appendingPathComponent(filename)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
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
        defer { lock.unlock() }
        var all = readAllLocked()
        all[draft.id] = draft
        writeAllLocked(all)
    }

    func remove(moduleID: String, itemID: String) {
        lock.lock()
        defer { lock.unlock() }
        var all = readAllLocked()
        guard all.removeValue(forKey: ModuleDraft.key(moduleID: moduleID, itemID: itemID)) != nil else { return }
        writeAllLocked(all)
    }

    func removeAll(for moduleID: String) {
        lock.lock()
        defer { lock.unlock() }
        var all = readAllLocked()
        let keysToRemove = all.filter { $0.value.moduleID == moduleID }.map(\.key)
        guard !keysToRemove.isEmpty else { return }
        for key in keysToRemove {
            all.removeValue(forKey: key)
        }
        writeAllLocked(all)
    }

    private func readAllLocked() -> [String: ModuleDraft] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        return (try? decoder.decode([String: ModuleDraft].self, from: data)) ?? [:]
    }

    private func writeAllLocked(_ all: [String: ModuleDraft]) {
        guard let data = try? encoder.encode(all) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}

final class LocalBreakdownStore: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()

    init(directoryURL: URL? = nil, filename: String = "orbitpile-refract-breakdowns.json") {
        let baseDirectory = LocalModuleStore.resolveDirectory(directoryURL)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        self.fileURL = baseDirectory.appendingPathComponent(filename)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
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
        defer { lock.unlock() }
        var all = readAllLocked()
        all[Self.key(moduleID: moduleID, refractID: refractID)] = rating
        writeAllLocked(all)
    }

    func remove(moduleID: String, refractID: String) {
        lock.lock()
        defer { lock.unlock() }
        var all = readAllLocked()
        guard all.removeValue(forKey: Self.key(moduleID: moduleID, refractID: refractID)) != nil else { return }
        writeAllLocked(all)
    }

    private func readAllLocked() -> [String: ModuleRating] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        return (try? decoder.decode([String: ModuleRating].self, from: data)) ?? [:]
    }

    private func writeAllLocked(_ all: [String: ModuleRating]) {
        guard let data = try? encoder.encode(all) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
