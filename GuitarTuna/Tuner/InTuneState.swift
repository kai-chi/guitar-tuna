/// Decides when a note counts as "in tune".
/// Entering needs ±5 cents; leaving needs more than ±7 cents, so the
/// indicator doesn't flicker when the pitch hovers at the edge.
struct InTuneState {
    static let enterCents = 5.0
    static let exitCents = 7.0

    private(set) var isInTune = false

    /// Pass nil when no pitch is detected (silence or noise).
    mutating func update(cents: Double?) -> Bool {
        guard let cents else {
            isInTune = false
            return false
        }
        isInTune = abs(cents) <= (isInTune ? Self.exitCents : Self.enterCents)
        return isInTune
    }
}
