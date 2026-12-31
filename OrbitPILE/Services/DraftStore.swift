import Foundation

final class DraftStore: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()

    init(directoryURL: URL? = nil, filename: String = "orbitpile-drafts.json") {
        let baseDirectory: URL
        if let directoryURL {
            baseDirectory = directoryURL
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            baseDirectory = support.appendingPathComponent("OrbitPILE", isDirectory: true)
        }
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

    func loadAll() -> [Int: CawpileDraft] {
        lock.lock()
        defer { lock.unlock() }
        return readDictionaryLocked()
    }

    func draft(for attemptId: Int) -> CawpileDraft? {
        loadAll()[attemptId]
    }

    func save(_ draft: CawpileDraft) {
        lock.lock()
        defer { lock.unlock() }
        var all = readDictionaryLocked()
        all[draft.attemptId] = draft
        writeDictionaryLocked(all)
    }

    func remove(attemptId: Int) {
        lock.lock()
        defer { lock.unlock() }
        var all = readDictionaryLocked()
        guard all.removeValue(forKey: attemptId) != nil else { return }
        writeDictionaryLocked(all)
    }

    func clearAll() {
        lock.lock()
        defer { lock.unlock() }
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func readDictionaryLocked() -> [Int: CawpileDraft] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        guard let decoded = try? decoder.decode([String: CawpileDraft].self, from: data) else {
            return [:]
        }
        var result: [Int: CawpileDraft] = [:]
        for (key, value) in decoded {
            if let id = Int(key) {
                result[id] = value
            }
        }
        return result
    }

    private func writeDictionaryLocked(_ dict: [Int: CawpileDraft]) {
        let stringKeyed = Dictionary(uniqueKeysWithValues: dict.map { (String($0.key), $0.value) })
        guard let data = try? encoder.encode(stringKeyed) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
