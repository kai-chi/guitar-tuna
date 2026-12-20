import Foundation

struct TimeSignature: Hashable, Identifiable, Sendable {
    /// Clicks per bar. For x/8 meters each eighth note is one click.
    let beats: Int
    let unit: Int
    /// Beat indices (0-based) that get an accent. Beat 0 always gets the strongest one.
    let accents: [Int]

    var id: String { label }
    var label: String { "\(beats)/\(unit)" }

    /// Bit i is set when beat i is accented.
    var accentMask: UInt64 {
        accents.reduce(0) { $0 | (1 << UInt64($1)) }
    }

    static let all: [TimeSignature] = [
        .init(beats: 1, unit: 4, accents: [0]),
        .init(beats: 2, unit: 4, accents: [0]),
        .init(beats: 3, unit: 4, accents: [0]),
        .init(beats: 4, unit: 4, accents: [0]),
        .init(beats: 5, unit: 4, accents: [0]),
        .init(beats: 6, unit: 4, accents: [0, 3]),
        .init(beats: 3, unit: 8, accents: [0]),
        .init(beats: 5, unit: 8, accents: [0, 3]),
        .init(beats: 6, unit: 8, accents: [0, 3]),
        .init(beats: 7, unit: 8, accents: [0]),
        .init(beats: 9, unit: 8, accents: [0, 3, 6]),
        .init(beats: 12, unit: 8, accents: [0, 3, 6, 9]),
    ]

    /// Shown as chips on the main screen; the rest live behind "•••".
    static let quickPicks: [TimeSignature] = ["2/4", "3/4", "4/4", "6/8"].compactMap(named)

    static let common = named("4/4")!

    static func named(_ label: String) -> TimeSignature? {
        all.first { $0.label == label }
    }
}

/// Number of evenly spaced clicks per beat.
enum Subdivision: Int, CaseIterable, Identifiable, Sendable {
    case none = 1
    case duplets = 2
    case triplets = 3
    case quadruplets = 4

    var id: Int { rawValue }

    var accessibilityName: String {
        switch self {
        case .none: "One click per beat"
        case .duplets: "Two clicks per beat"
        case .triplets: "Triplets"
        case .quadruplets: "Four clicks per beat"
        }
    }
}
