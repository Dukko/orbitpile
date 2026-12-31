import Foundation

enum DemoBookRepository {
    static func initialBooks() -> [ReadingHistoryItem] {
        [
            ReadingHistoryItem(
                id: 901,
                bookId: 901,
                title: "The Glass Observatory",
                authors: ["Maren Halvorsen"],
                seriesName: "Northlight",
                seriesIndex: "1",
                format: "epub",
                pageCount: 364,
                startedOn: "2026-12-18",
                endedOn: "2026-12-28",
                rating: nil,
                cawpile: nil,
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#E0523E",
                    baseHex: "#1F4E8C",
                    accentHex: "#F4C26B",
                    inkHex: "#F6F1E7",
                    badgeText: "Fiction"
                )
            ),
            ReadingHistoryItem(
                id: 902,
                bookId: 902,
                title: "Salt & Lanterns",
                authors: ["Kofi Mensah"],
                format: "epub",
                pageCount: 298,
                startedOn: "2026-12-14",
                endedOn: "2026-12-24",
                rating: nil,
                cawpile: nil,
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#1F4E8C",
                    baseHex: "#D14C3B",
                    accentHex: "#F7E6C4",
                    inkHex: "#FFFDF8",
                    badgeText: "Mystery"
                )
            ),
            ReadingHistoryItem(
                id: 903,
                bookId: 903,
                title: "How Forests Remember",
                authors: ["Dr. S. Takahashi"],
                format: "audiobook",
                pageCount: 320,
                startedOn: "2026-12-08",
                endedOn: "2026-12-19",
                seconds: 34200,
                rating: nil,
                cawpile: nil,
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#D9961A",
                    baseHex: "#28665A",
                    accentHex: "#E9D9A9",
                    inkHex: "#F7F5EE",
                    badgeText: "Non-fiction"
                )
            ),
            ReadingHistoryItem(
                id: 904,
                bookId: 904,
                title: "Paper Orbit",
                authors: ["Camila Duarte"],
                format: "epub",
                pageCount: 256,
                startedOn: "2026-12-04",
                endedOn: "2026-12-14",
                rating: nil,
                cawpile: nil,
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#E0523E",
                    baseHex: "#2E3557",
                    accentHex: "#F2A68D",
                    inkHex: "#F7F3EB",
                    badgeText: "Sci-fi"
                )
            ),
            ReadingHistoryItem(
                id: 905,
                bookId: 905,
                title: "Station Nine, Quietly",
                authors: ["Tessa Gallagher"],
                format: "epub",
                pageCount: 284,
                startedOn: "2026-12-01",
                endedOn: "2026-12-11",
                rating: 4,
                ratingExact: nil,
                cawpile: nil,
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#E0523E",
                    baseHex: "#31587A",
                    accentHex: "#CBE0F5",
                    inkHex: "#F7F9FC",
                    badgeText: "Stars only"
                )
            ),
            makeRated(
                id: 906,
                title: "Bramble & Clockwork",
                authors: ["Owen Pritchard"],
                format: "epub",
                pageCount: 412,
                endedOn: "2026-11-29",
                variant: .fiction,
                scores: CawpileScores(c: 9, a: 9, w: 8, p: 8, i: 9, l: 8, e: 10),
                style: DemoCoverStyle(
                    spineHex: "#28665A",
                    baseHex: "#B56A2B",
                    accentHex: "#F6E5B8",
                    inkHex: "#FFFDF8",
                    badgeText: "Fantasy"
                )
            ),
            makeRated(
                id: 907,
                title: "Small Rooms, Loud Minds",
                authors: ["Hannah Lindholm"],
                format: "audiobook",
                pageCount: 272,
                endedOn: "2026-11-18",
                variant: .nonfiction,
                scores: CawpileScores(c: 8, a: 9, w: 9, p: 9, i: 8, l: 8, e: 9),
                style: DemoCoverStyle(
                    spineHex: "#E0523E",
                    baseHex: "#1E446E",
                    accentHex: "#E8C5B8",
                    inkHex: "#F8F4EC",
                    badgeText: "Essays"
                )
            ),
            makeRated(
                id: 908,
                title: "A Map of Wet Pavements",
                authors: ["Nadia Benali"],
                format: "epub",
                pageCount: 238,
                endedOn: "2026-11-05",
                variant: .fiction,
                scores: CawpileScores(c: 7, a: 8, w: 7, p: 6, i: 7, l: 7, e: 7),
                style: DemoCoverStyle(
                    spineHex: "#D9961A",
                    baseHex: "#4D5061",
                    accentHex: "#E4D7C5",
                    inkHex: "#F7F4EE",
                    badgeText: "Fiction"
                )
            ),
        ]
    }

    static func initialSeedDraft() -> CawpileDraft {
        CawpileDraft(
            attemptId: 901,
            bookId: 901,
            bookTitle: "The Glass Observatory",
            variant: .fiction,
            scores: [
                .c: 9,
                .a: 8,
                .w: 9,
            ],
            currentSlot: .p,
            updatedAt: Date()
        )
    }

    private static func makeRated(
        id: Int,
        title: String,
        authors: [String],
        format: String,
        pageCount: Int,
        endedOn: String,
        variant: CawpileVariant,
        scores: CawpileScores,
        style: DemoCoverStyle
    ) -> ReadingHistoryItem {
        let score = CawpileEngine.score(for: scores)
        let stars = CawpileEngine.stars(for: score)
        return ReadingHistoryItem(
            id: id,
            bookId: id,
            title: title,
            authors: authors,
            format: format,
            pageCount: pageCount,
            endedOn: endedOn,
            rating: stars.rounded(),
            ratingExact: stars.rounded() == stars ? nil : stars,
            cawpile: CawpileRating(variant: variant, scores: scores, score: score),
            demoCoverStyle: style
        )
    }
}
