import Foundation

/// Derives a tempo from the average interval of the most recent taps.
struct TapTempo {
    var resetAfter: TimeInterval = 2
    var maxTaps = 5
    private var taps: [TimeInterval] = []

    /// Records a tap at `time` (seconds) and returns the tempo in BPM once there are two taps.
    mutating func tap(at time: TimeInterval) -> Int? {
        if let last = taps.last, time - last > resetAfter {
            taps.removeAll()
        }
        taps.append(time)
        if taps.count > maxTaps {
            taps.removeFirst(taps.count - maxTaps)
        }
        guard taps.count >= 2, let first = taps.first, let last = taps.last, last > first else { return nil }
        let average = (last - first) / Double(taps.count - 1)
        return Int((60 / average).rounded())
    }
}
