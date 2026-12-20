import Foundation

/// A detected frequency expressed as the nearest equal-tempered note plus a cents offset.
struct NoteReading: Equatable, Sendable {
    let frequency: Double
    /// Natural note letter, e.g. "G".
    let letter: String
    /// "♯" for sharp notes, nil for naturals.
    let accidental: String?
    /// Scientific pitch octave (A4 = 440 Hz).
    let octave: Int
    /// Offset from the nearest note, in the range -50...50.
    let cents: Double

    private static let names: [(String, String?)] = [
        ("C", nil), ("C", "♯"), ("D", nil), ("D", "♯"), ("E", nil), ("F", nil),
        ("F", "♯"), ("G", nil), ("G", "♯"), ("A", nil), ("A", "♯"), ("B", nil),
    ]

    init(frequency: Double, referenceA4: Double = 440) {
        let midi = 69 + 12 * log2(frequency / referenceA4)
        let nearest = Int(midi.rounded())
        let pitchClass = ((nearest % 12) + 12) % 12
        self.frequency = frequency
        self.letter = Self.names[pitchClass].0
        self.accidental = Self.names[pitchClass].1
        self.octave = Int((Double(nearest) / 12).rounded(.down)) - 1
        self.cents = (midi - Double(nearest)) * 100
    }

    var name: String { letter + (accidental ?? "") + String(octave) }
}

/// Signed distance between two frequencies in cents.
func centsBetween(_ a: Double, _ b: Double) -> Double {
    1200 * log2(a / b)
}
