import Foundation

final class DraftStore: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()
    private let writeQueue = DispatchQueue(label: "com.dukko.orbitpile.draft-store", qos: .utility)
    private var cached: [Int: CawpileDraft]?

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
        var all = readDictionaryLocked()
        all[draft.attemptId] = draft
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func remove(attemptId: Int) {
        lock.lock()
        var all = readDictionaryLocked()
        guard all.removeValue(forKey: attemptId) != nil else {
            lock.unlock()
            return
        }
        cached = all
        let snapshot = all
        lock.unlock()
        scheduleWrite(snapshot)
    }

    func clearAll() {
        lock.lock()
        cached = [:]
        lock.unlock()
        let url = fileURL
        writeQueue.async {
            try? FileManager.default.removeItem(at: url)
        }
    }

    func flush() {
        writeQueue.sync {}
    }

    private func readDictionaryLocked() -> [Int: CawpileDraft] {
        if let cached { return cached }
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? decoder.decode([String: CawpileDraft].self, from: data)
        else {
            cached = [:]
            return [:]
        }
        var result: [Int: CawpileDraft] = [:]
        for (key, value) in decoded {
            if let id = Int(key) {
                result[id] = value
            }
        }
        cached = result
        return result
    }

    private func scheduleWrite(_ dict: [Int: CawpileDraft]) {
        let url = fileURL
        let encoder = self.encoder
        writeQueue.async {
            let stringKeyed = Dictionary(uniqueKeysWithValues: dict.map { (String($0.key), $0.value) })
            guard let data = try? encoder.encode(stringKeyed) else { return }
            try? data.write(to: url, options: [.atomic])
        }
    }
}
