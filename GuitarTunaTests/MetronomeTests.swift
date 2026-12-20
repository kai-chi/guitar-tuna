import Testing
@testable import GuitarTuna

struct TapTempoTests {
    @Test func steadyTapsGiveTempo() {
        var tap = TapTempo()
        #expect(tap.tap(at: 10.0) == nil)
        #expect(tap.tap(at: 10.5) == 120)
        #expect(tap.tap(at: 11.0) == 120)
    }

    @Test func averagesRecentTaps() {
        var tap = TapTempo()
        _ = tap.tap(at: 0)
        _ = tap.tap(at: 0.5)
        _ = tap.tap(at: 1.0)
        #expect(tap.tap(at: 1.6) == 113) // 1.6 s over 3 intervals
    }

    @Test func longPauseStartsOver() {
        var tap = TapTempo()
        _ = tap.tap(at: 0)
        _ = tap.tap(at: 1)
        #expect(tap.tap(at: 5) == nil)
        #expect(tap.tap(at: 5.25) == 240)
    }
}

struct TimeSignatureTests {
    @Test func quickPicksAndCatalog() {
        #expect(TimeSignature.quickPicks.map(\.label) == ["2/4", "3/4", "4/4", "6/8"])
        #expect(TimeSignature.all.count == 12)
        #expect(TimeSignature.named("12/8")?.accentMask == 0b1001001001)
    }
}

struct ClickRendererTests {
    /// Renders `seconds` of audio in realistic buffer sizes and returns click onset frames.
    private func onsets(renderer: ClickRenderer, sampleRate: Double, seconds: Double) -> [(frame: Int, peak: Float)] {
        let total = Int(sampleRate * seconds)
        var output = [Float](repeating: 0, count: total)
        output.withUnsafeMutableBufferPointer { buf in
            var position = 0
            let sizes = [512, 471, 1024, 256]
            var k = 0
            while position < total {
                let n = min(sizes[k % sizes.count], total - position)
                renderer.render(frameCount: n, into: buf.baseAddress! + position)
                position += n
                k += 1
            }
        }
        var result: [(Int, Float)] = []
        var i = 0
        while i < total {
            let quietBefore = (i < 1 || output[i - 1] == 0) && (i < 2 || output[i - 2] == 0)
            if output[i] != 0, quietBefore {
                let end = min(total, i + renderer.clickLength)
                let peak = output[i..<end].map(abs).max() ?? 0
                result.append((i, peak))
                i += renderer.clickLength
            } else {
                i += 1
            }
        }
        return result
    }

    private func makeRenderer(bpm: Double, signature: TimeSignature, subdivision: Int = 1) -> ClickRenderer {
        let r = ClickRenderer()
        r.prepare(sampleRate: 48_000)
        r.bpmMilli.store(Int(bpm * 1000), ordering: .relaxed)
        r.beatsPerBar.store(signature.beats, ordering: .relaxed)
        r.accentMask.store(signature.accentMask, ordering: .relaxed)
        r.subdivision.store(subdivision, ordering: .relaxed)
        r.generation.add(1, ordering: .relaxed)
        r.isPlaying.store(true, ordering: .relaxed)
        return r
    }

    @Test func clicksDoNotDrift() {
        let bpm = 97.0
        let r = makeRenderer(bpm: bpm, signature: .common)
        let found = onsets(renderer: r, sampleRate: 48_000, seconds: 60)
        let interval = 48_000 * 60 / bpm
        #expect(found.count == 97)
        let first = found[0].frame
        for (k, onset) in found.enumerated() {
            let expected = first + Int((Double(k) * interval).rounded(.up))
            #expect(abs(onset.frame - expected) <= 1, "click \(k) at \(onset.frame), expected \(expected)")
        }
    }

    @Test func sixEightAccentsBeatsOneAndFour() {
        let r = makeRenderer(bpm: 180, signature: TimeSignature.named("6/8")!)
        let peaks = onsets(renderer: r, sampleRate: 48_000, seconds: 2).prefix(6).map(\.peak)
        #expect(peaks.count == 6)
        #expect(peaks[0] > peaks[3])
        #expect(peaks[3] > peaks[1])
        #expect(abs(peaks[1] - peaks[2]) < 0.01)
    }

    @Test func subdivisionAddsQuieterClicks() {
        let r = makeRenderer(bpm: 60, signature: .common, subdivision: 3)
        let found = onsets(renderer: r, sampleRate: 48_000, seconds: 2)
        #expect(found.count == 6)
        #expect(found[1].peak < found[0].peak / 2)
        #expect(abs(found[1].frame - found[0].frame - 16_000) <= 1)
    }

    @Test func fastestSettingKeepsEveryClickSeparate() {
        let r = makeRenderer(bpm: 500, signature: .common, subdivision: 4)
        let found = onsets(renderer: r, sampleRate: 48_000, seconds: 1)
        let interval = 48_000.0 * 60 / 500 / 4 // 1440 frames = 30 ms
        #expect(r.clickLength < Int(interval))
        #expect(found.count == 34) // 500/60 beats × 4 in one second, rounded up
        for (k, onset) in found.enumerated() {
            let expected = found[0].frame + Int((Double(k) * interval).rounded(.up))
            #expect(abs(onset.frame - expected) <= 1)
        }
    }

    @Test func modelAcceptsUpTo500() {
        #expect(MetronomeModel.tempoRange == 30...500)
    }

    @Test func silentWhenStopped() {
        let r = makeRenderer(bpm: 120, signature: .common)
        r.isPlaying.store(false, ordering: .relaxed)
        #expect(onsets(renderer: r, sampleRate: 48_000, seconds: 1).isEmpty)
    }
}
