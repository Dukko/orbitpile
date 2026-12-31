import Foundation

enum CawpileSlot: String, CaseIterable, Codable, Identifiable, Sendable {
    case c, a, w, p, i, l, e

    var id: String { rawValue }

    var letter: String { rawValue.uppercased() }

    var index: Int {
        Self.allCases.firstIndex(of: self) ?? 0
    }

    var next: CawpileSlot? {
        let nextIndex = index + 1
        return nextIndex < Self.allCases.count ? Self.allCases[nextIndex] : nil
    }

    var previous: CawpileSlot? {
        let prevIndex = index - 1
        return prevIndex >= 0 ? Self.allCases[prevIndex] : nil
    }

    var sfSymbol: String {
        switch self {
        case .c: return "person.2"
        case .a: return "sparkles"
        case .w: return "pencil.and.outline"
        case .p: return "arrow.triangle.branch"
        case .i: return "flame"
        case .l: return "puzzlepiece"
        case .e: return "heart"
        }
    }

    func sfSymbol(for variant: CawpileVariant) -> String {
        guard variant == .nonfiction else { return sfSymbol }
        switch self {
        case .c: return "checkmark.shield"
        case .a: return "quote.bubble"
        case .w: return "pencil.and.outline"
        case .p: return "lightbulb"
        case .i: return "flame"
        case .l: return "point.3.connected.trianglepath.dotted"
        case .e: return "heart"
        }
    }
}

enum CawpileVariant: String, CaseIterable, Codable, Identifiable, Sendable {
    case fiction
    case nonfiction

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .fiction: return "Fiction"
        case .nonfiction: return "Non-fiction"
        }
    }

    var shortName: String {
        switch self {
        case .fiction: return "Fiction"
        case .nonfiction: return "Non-fiction"
        }
    }
}

struct CawpileScores: Codable, Equatable, Sendable {
    var c: Int
    var a: Int
    var w: Int
    var p: Int
    var i: Int
    var l: Int
    var e: Int

    init(c: Int, a: Int, w: Int, p: Int, i: Int, l: Int, e: Int) {
        self.c = Self.clamp(c)
        self.a = Self.clamp(a)
        self.w = Self.clamp(w)
        self.p = Self.clamp(p)
        self.i = Self.clamp(i)
        self.l = Self.clamp(l)
        self.e = Self.clamp(e)
    }

    init?(dictionary: [CawpileSlot: Int]) {
        guard
            let c = dictionary[.c],
            let a = dictionary[.a],
            let w = dictionary[.w],
            let p = dictionary[.p],
            let i = dictionary[.i],
            let l = dictionary[.l],
            let e = dictionary[.e],
            [c, a, w, p, i, l, e].allSatisfy({ (1...10).contains($0) })
        else {
            return nil
        }
        self.init(c: c, a: a, w: w, p: p, i: i, l: l, e: e)
    }

    subscript(slot: CawpileSlot) -> Int {
        get {
            switch slot {
            case .c: return c
            case .a: return a
            case .w: return w
            case .p: return p
            case .i: return i
            case .l: return l
            case .e: return e
            }
        }
        set {
            let clamped = Self.clamp(newValue)
            switch slot {
            case .c: c = clamped
            case .a: a = clamped
            case .w: w = clamped
            case .p: p = clamped
            case .i: i = clamped
            case .l: l = clamped
            case .e: e = clamped
            }
        }
    }

    var dictionary: [CawpileSlot: Int] {
        [
            .c: c,
            .a: a,
            .w: w,
            .p: p,
            .i: i,
            .l: l,
            .e: e,
        ]
    }

    var sum: Int {
        c + a + w + p + i + l + e
    }

    private static func clamp(_ value: Int) -> Int {
        min(max(value, CawpileEngine.minScore), CawpileEngine.maxScore)
    }
}

struct CawpileRating: Codable, Equatable, Sendable {
    var variant: CawpileVariant
    var scores: CawpileScores
    var score: Double
}

struct SaveCawpileRequest: Codable, Equatable, Sendable {
    var variant: CawpileVariant
    var scores: CawpileScores
}

enum VibeBand: String, CaseIterable, Identifiable, Sendable {
    case low
    case mid
    case high

    var id: String { rawValue }

    var range: ClosedRange<Int> {
        switch self {
        case .low: return 1...4
        case .mid: return 5...7
        case .high: return 8...10
        }
    }

    var rangeLabel: String {
        switch self {
        case .low: return "1–4"
        case .mid: return "5–7"
        case .high: return "8–10"
        }
    }

    var defaultScore: Int {
        switch self {
        case .low: return 3
        case .mid: return 6
        case .high: return 9
        }
    }

    func contains(_ value: Int) -> Bool {
        range.contains(value)
    }

    static func band(for value: Int) -> VibeBand {
        switch value {
        case ...4: return .low
        case 5...7: return .mid
        default: return .high
        }
    }
}

enum CawpileEngine {
    static let minScore = 1
    static let maxScore = 10

    /// Exact BookOrbit formula: mean of seven whole scores rounded to one decimal place.
    static func score(for scores: CawpileScores) -> Double {
        let tenths = ((Double(scores.sum) * 10.0) / Double(CawpileSlot.allCases.count)).rounded()
        return Double(Int(tenths)) / 10.0
    }

    /// Exact BookOrbit formula: round score to whole number, then halve into 0.5–5.0 stars.
    static func stars(for score: Double) -> Double {
        let tenths = min(max(Int((score * 10.0).rounded()), minScore * 10), maxScore * 10)
        return Double((tenths + 5) / 10) / 2.0
    }

    /// Displays `10` without trailing decimal and every other value with one decimal.
    static func formattedScore(_ score: Double) -> String {
        if score == Double(maxScore) {
            return "10"
        }
        return String(format: "%.1f", score)
    }

    static func formattedStars(_ stars: Double) -> String {
        if stars.rounded() == stars {
            return String(format: "%.0f", stars)
        }
        return String(format: "%.1f", stars)
    }
}
