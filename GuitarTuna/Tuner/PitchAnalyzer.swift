import Foundation

/// Turns a stream of microphone samples into a stable frequency estimate.
/// Used only from the audio tap thread, so it holds mutable state without locking.
final class PitchAnalyzer: @unchecked Sendable {
    private var detector: YINPitchDetector
    private var window: [Float]
    private var filled = 0
    /// Minimum RMS level treated as sound (about -52 dBFS).
    private let silenceRMS: Float = 0.0025

    private var history: [Double] = []
    private var candidate: Double?

    init(sampleRate: Double) {
        detector = YINPitchDetector(sampleRate: sampleRate)
        window = Array(repeating: 0, count: detector.requiredSampleCount)
    }

    /// Appends new samples and returns the current smoothed pitch, or nil for silence/noise.
    func process(_ samples: UnsafeBufferPointer<Float>) -> Double? {
        append(samples)
        guard filled == window.count else { return nil }

        let raw: Double? = window.withUnsafeBufferPointer { buffer in
            var sumSquares: Float = 0
            for v in buffer { sumSquares += v * v }
            let rms = (sumSquares / Float(buffer.count)).squareRoot()
            guard rms >= silenceRMS else { return nil }
            return detector.detect(buffer)
        }
        return smooth(raw)
    }

    private func append(_ samples: UnsafeBufferPointer<Float>) {
        let n = samples.count
        let size = window.count
        window.withUnsafeMutableBufferPointer { dst in
            guard let d = dst.baseAddress, let s = samples.baseAddress else { return }
            if n >= size {
                d.update(from: s + (n - size), count: size)
            } else {
                d.update(from: d + n, count: size - n)
                (d + (size - n)).update(from: s, count: n)
            }
        }
        filled = min(size, filled + n)
    }

    /// Median of the last three estimates. A jump of more than a semitone is only
    /// accepted once a second frame confirms it, which hides one-off octave errors.
    private func smooth(_ frequency: Double?) -> Double? {
        guard let frequency else {
            history.removeAll()
            candidate = nil
            return nil
        }
        if let last = history.last, abs(centsBetween(frequency, last)) > 100 {
            if let c = candidate, abs(centsBetween(frequency, c)) < 50 {
                history = [c, frequency]
                candidate = nil
            } else {
                candidate = frequency
                return median(history)
            }
        } else {
            history.append(frequency)
            if history.count > 3 { history.removeFirst() }
            candidate = nil
        }
        return median(history)
    }

    private func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
    }
}
