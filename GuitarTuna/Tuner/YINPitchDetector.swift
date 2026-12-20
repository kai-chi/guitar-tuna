import Accelerate

/// Monophonic pitch detection with the YIN algorithm
/// (de Cheveigné & Kawahara, 2002). Allocation-free after init.
struct YINPitchDetector {
    let sampleRate: Double
    let minLag: Int
    let maxLag: Int
    let windowSize: Int
    /// Upper bound for the cumulative mean normalized difference at the chosen lag.
    /// Lower = stricter about what counts as a pitched sound.
    var threshold: Float = 0.15

    private var difference: [Double]
    private var normalized: [Float]
    private var energyPrefix: [Double]

    /// Number of samples `detect` needs.
    var requiredSampleCount: Int { windowSize + maxLag }

    init(sampleRate: Double, minFrequency: Double = 30, maxFrequency: Double = 1500) {
        self.sampleRate = sampleRate
        minLag = max(2, Int(sampleRate / maxFrequency))
        maxLag = Int((sampleRate / minFrequency).rounded(.up))
        windowSize = maxLag
        difference = Array(repeating: 0, count: maxLag + 1)
        normalized = Array(repeating: 1, count: maxLag + 1)
        energyPrefix = Array(repeating: 0, count: windowSize + maxLag + 1)
    }

    /// Returns the fundamental frequency in Hz, or nil when the signal is not clearly pitched.
    mutating func detect(_ samples: UnsafeBufferPointer<Float>) -> Double? {
        guard samples.count >= requiredSampleCount, let base = samples.baseAddress else { return nil }
        let w = windowSize
        let count = requiredSampleCount

        // Prefix sums of squared samples give the energy of any window in O(1).
        var acc = 0.0
        energyPrefix[0] = 0
        for i in 0..<count {
            let v = Double(base[i])
            acc += v * v
            energyPrefix[i + 1] = acc
        }
        let e0 = energyPrefix[w]

        // Step 2–3: difference function and its cumulative mean normalization.
        normalized[0] = 1
        var running = 0.0
        for tau in 1...maxLag {
            var dot: Float = 0
            vDSP_dotpr(base, 1, base + tau, 1, &dot, vDSP_Length(w))
            let eTau = energyPrefix[tau + w] - energyPrefix[tau]
            let d = max(0, e0 + eTau - 2 * Double(dot))
            difference[tau] = d
            running += d
            normalized[tau] = running > 0 ? Float(d * Double(tau) / running) : 1
        }

        // Step 4: first dip under the threshold, followed down to its local minimum.
        var estimate = -1
        var tau = minLag
        while tau <= maxLag {
            if normalized[tau] < threshold {
                while tau + 1 <= maxLag, normalized[tau + 1] < normalized[tau] { tau += 1 }
                estimate = tau
                break
            }
            tau += 1
        }
        guard estimate > 0 else { return nil }

        // Step 5: parabolic interpolation on the raw difference for sub-sample precision.
        var refined = Double(estimate)
        if estimate > 1, estimate < maxLag {
            let s0 = difference[estimate - 1]
            let s1 = difference[estimate]
            let s2 = difference[estimate + 1]
            let denom = s0 - 2 * s1 + s2
            if denom > 0 {
                refined += 0.5 * (s0 - s2) / denom
            }
        }
        return sampleRate / refined
    }
}
