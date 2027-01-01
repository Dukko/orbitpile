import XCTest
@testable import OrbitPILE

final class DraftStoreTests: XCTestCase {
    func testSaveReloadAndRemoveDraft() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("orbitpile-draft-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = DraftStore(directoryURL: tempDir)
        let draft = CawpileDraft(
            attemptId: 77,
            bookId: 12,
            bookTitle: "The Glass Observatory",
            variant: .fiction,
            scores: [.c: 9, .a: 8, .w: 9],
            currentSlot: .p,
            updatedAt: Date(timeIntervalSince1970: 1_767_200_000)
        )

        store.save(draft)
        store.flush()

        let reloaded = DraftStore(directoryURL: tempDir)
        let loaded = reloaded.draft(for: 77)
        XCTAssertNotNil(loaded)
        XCTAssertEqual(loaded?.bookTitle, "The Glass Observatory")
        XCTAssertEqual(loaded?.scoredCount, 3)
        XCTAssertEqual(loaded?.currentSlot, .p)
        XCTAssertEqual(loaded?.scores[.a], 8)

        reloaded.remove(attemptId: 77)
        reloaded.flush()
        XCTAssertNil(DraftStore(directoryURL: tempDir).draft(for: 77))
    }
}
