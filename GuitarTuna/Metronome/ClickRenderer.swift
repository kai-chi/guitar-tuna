import Foundation
import Synchronization

/// Generates metronome clicks sample by sample on the audio render thread.
///
/// Clicks are scheduled by counting samples, with a fractional remainder, so tempo
/// never drifts. The main thread changes settings through atomics; everything else
/// below is touched only by the render thread (or while the engine is stopped).
final class ClickRenderer: @unchecked Sendable {
    // Written by the main thread, read by the render thread.
    let isPlaying = Atomic<Bool>(false)
    let bpmMilli = Atomic<Int>(120_000)
    let beatsPerBar = Atomic<Int>(4)
    let accentMask = Atomic<UInt64>(1)
    let subdivision = Atomic<Int>(1)
    /// Bumping this restarts the bar from beat 1 on the next render cycle.
    let generation = Atomic<Int>(0)

    /// Beat index of the most recent click (written by the render thread), -1 when idle.
    let currentBeat = Atomic<Int>(-1)

    enum Kind: Int, CaseIterable {
        case downbeat, accent, beat, subdivision
    }

    private(set) var sampleRate: Double = 0
    private(set) var clickLength = 0
    private var waveforms = UnsafeMutableBufferPointer<Float>(start: nil, count: 0)

    // Render-thread state.
    private var lastGeneration = -1
    private var tick = 0
    private var framesToNextTick = 0.0
    private var clickKind = 0
    private var clickPosition = -1

    deinit {
        waveforms.deallocate()
    }

    /// Builds the click sounds for `sampleRate`. Call only while the engine is stopped.
    func prepare(sampleRate: Double) {
        guard sampleRate != self.sampleRate else { return }
        self.sampleRate = sampleRate
        // 28 ms: shorter than the gap between clicks even at 500 BPM with
        // sixteenth subdivisions (30 ms), so clicks never cut each other off.
        clickLength = Int(sampleRate * 0.028)
        waveforms.deallocate()
        waveforms = .allocate(capacity: clickLength * Kind.allCases.count)
        for kind in Kind.allCases {
            let (frequency, gain): (Double, Double) = switch kind {
            case .downbeat: (1760, 0.9)
            case .accent: (1320, 0.75)
            case .beat: (1100, 0.6)
            case .subdivision: (1100, 0.28)
            }
            let offset = kind.rawValue * clickLength
            let fadeStart = clickLength - Int(sampleRate * 0.005)
            for i in 0..<clickLength {
                let t = Double(i) / sampleRate
                // Fast attack, short exponential decay, plus a brief inharmonic
                // overtone: reads as a dry wood-block "tock".
                let envelope = (1 - exp(-t / 0.0006)) * exp(-t / 0.011)
                let body = sin(2 * .pi * frequency * t)
                let knock = 0.45 * sin(2 * .pi * frequency * 2.76 * t) * exp(-t / 0.003)
                var sample = gain * envelope * (body + knock) / 1.45
                if i >= fadeStart {
                    sample *= Double(clickLength - i) / Double(clickLength - fadeStart)
                }
                waveforms[offset + i] = Float(sample)
            }
        }
    }

    /// Fills `output` with `frameCount` mono samples.
    func render(frameCount: Int, into output: UnsafeMutablePointer<Float>) {
        let playing = isPlaying.load(ordering: .sequentiallyConsistent)
        let gen = generation.load(ordering: .sequentiallyConsistent)
        if gen != lastGeneration {
            lastGeneration = gen
            tick = 0
            framesToNextTick = 0
        }

        let bpm = Double(bpmMilli.load(ordering: .relaxed)) / 1000
        let sub = max(1, subdivision.load(ordering: .relaxed))
        let beats = max(1, beatsPerBar.load(ordering: .relaxed))
        let mask = accentMask.load(ordering: .relaxed)
        let interval = sampleRate * 60 / bpm / Double(sub)

        for i in 0..<frameCount {
            if playing, framesToNextTick <= 0 {
                if tick % sub == 0 {
                    let beat = (tick / sub) % beats
                    let kind: Kind = beat == 0 ? .downbeat : ((mask >> UInt64(beat)) & 1 == 1 ? .accent : .beat)
                    clickKind = kind.rawValue
                    currentBeat.store(beat, ordering: .relaxed)
                } else {
                    clickKind = Kind.subdivision.rawValue
                }
                clickPosition = 0
                framesToNextTick += interval
                tick += 1
            }

            var sample: Float = 0
            if clickPosition >= 0 {
                sample = waveforms[clickKind * clickLength + clickPosition]
                clickPosition += 1
                if clickPosition == clickLength { clickPosition = -1 }
            }
            output[i] = sample
            if playing { framesToNextTick -= 1 }
        }
    }
}
