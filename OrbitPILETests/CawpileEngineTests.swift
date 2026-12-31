import XCTest
@testable import OrbitPILE

final class CawpileEngineTests: XCTestCase {
    /// Helper creating seven whole scores in 1...10 that add up to `sum`, mirroring BookOrbit's e2e spec.
    private func scoresSumming(_ sum: Int) -> CawpileScores {
        var rest = sum - 7
        var values: [Int] = []
        for _ in 0..<7 {
            let extra = min(9, rest)
            rest -= extra
            values.append(1 + extra)
        }
        return CawpileScores(
            c: values[0],
            a: values[1],
            w: values[2],
            p: values[3],
            i: values[4],
            l: values[5],
            e: values[6]
        )
    }

    func testExactBookOrbitRoundingCases() {
        // Verbatim from bookorbit/bookorbit server/test/cawpile-ratings.e2e-spec.ts
        let cases: [(sum: Int, score: Double, stars: Double)] = [
            (7, 1.0, 0.5),
            (10, 1.4, 0.5),
            (11, 1.6, 1.0),
            (18, 2.6, 1.5),
            (35, 5.0, 2.5),
            (45, 6.4, 3.0),
            (46, 6.6, 3.5),
            (49, 7.0, 3.5),
            (59, 8.4, 4.0),
            (60, 8.6, 4.5),
            (63, 9.0, 4.5),
            (66, 9.4, 4.5),
            (67, 9.6, 5.0),
            (70, 10.0, 5.0),
        ]

        for testCase in cases {
            let scores = scoresSumming(testCase.sum)
            let actualScore = CawpileEngine.score(for: scores)
            let actualStars = CawpileEngine.stars(for: actualScore)
            XCTAssertEqual(actualScore, testCase.score, accuracy: 0.001, "Score mismatch for sum \(testCase.sum)")
            XCTAssertEqual(actualStars, testCase.stars, accuracy: 0.001, "Stars mismatch for sum \(testCase.sum)")
        }
    }

    func testFormattingScoreAndStars() {
        XCTAssertEqual(CawpileEngine.formattedScore(10.0), "10")
        XCTAssertEqual(CawpileEngine.formattedScore(8.4), "8.4")
        XCTAssertEqual(CawpileEngine.formattedScore(7.0), "7.0")
        XCTAssertEqual(CawpileEngine.formattedStars(4.0), "4")
        XCTAssertEqual(CawpileEngine.formattedStars(4.5), "4.5")
    }

    func testVibeBandCoversEveryIntegerFromOneToTen() {
        XCTAssertEqual(VibeBand.band(for: 1), .low)
        XCTAssertEqual(VibeBand.band(for: 4), .low)
        XCTAssertEqual(VibeBand.band(for: 5), .mid)
        XCTAssertEqual(VibeBand.band(for: 7), .mid)
        XCTAssertEqual(VibeBand.band(for: 8), .high)
        XCTAssertEqual(VibeBand.band(for: 10), .high)
    }

    func testGuideCompletenessForBothVariants() {
        for variant in CawpileVariant.allCases {
            for slot in CawpileSlot.allCases {
                let guide = CawpileGuide.guide(for: slot, variant: variant)
                XCTAssertFalse(guide.name.isEmpty, "\(variant).\(slot) missing name")
                XCTAssertFalse(guide.shortPrompt.isEmpty, "\(variant).\(slot) missing prompt")
                XCTAssertFalse(guide.plainExplanation.isEmpty, "\(variant).\(slot) missing explanation")
                XCTAssertFalse(guide.notToOverthink.isEmpty, "\(variant).\(slot) missing reassurance")
                XCTAssertEqual(guide.reflectionQuestions.count, 3, "\(variant).\(slot) should have 3 reflection questions")

                for band in VibeBand.allCases {
                    XCTAssertFalse(guide.vibeCopy(for: band).title.isEmpty, "\(variant).\(slot).\(band) missing title")
                }
                for score in 1...10 {
                    XCTAssertFalse(guide.anchor(for: score).isEmpty, "\(variant).\(slot) missing anchor for \(score)")
                }

                let allStrings = [
                    guide.name,
                    guide.shortPrompt,
                    guide.plainExplanation,
                    guide.notToOverthink,
                ]
                    + guide.reflectionQuestions
                    + VibeBand.allCases.flatMap { [guide.vibeCopy(for: $0).title, guide.vibeCopy(for: $0).subtitle] }
                    + (1...10).map { guide.anchor(for: $0) }

                for text in allStrings {
                    XCTAssertFalse(text.contains("—"), "\(variant).\(slot) contains em-dash: \(text)")
                    XCTAssertFalse(text.contains("*"), "\(variant).\(slot) contains raw asterisk: \(text)")
                }
            }
        }
    }
}
