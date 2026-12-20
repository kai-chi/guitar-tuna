import Foundation
import Testing
@testable import GuitarTuna

/// Plucked-string-like test signal: fundamental plus decaying harmonics.
private func pluck(frequency: Double, sampleRate: Double, count: Int,
                   harmonics: [Double] = [1, 0.6, 0.4, 0.25, 0.15], amplitude: Double = 0.3) -> [Float] {
    (0..<count).map { i in
        let t = Double(i) / sampleRate
        var v = 0.0
        for (n, a) in harmonics.enumerated() {
            v += a * sin(2 * .pi * frequency * Double(n + 1) * t + Double(n))
        }
        return Float(amplitude * v / harmonics.reduce(0, +))
    }
}

struct PitchDetectionTests {
    static let guitarStrings = [82.41, 110.0, 146.83, 196.0, 246.94, 329.63]

    @Test(arguments: guitarStrings, [44_100.0, 48_000.0])
    func detectsGuitarStringsWithinOneCent(frequency: Double, sampleRate: Double) throws {
        var detector = YINPitchDetector(sampleRate: sampleRate)
        let signal = pluck(frequency: frequency, sampleRate: sampleRate, count: detector.requiredSampleCount)
        let detected = try #require(signal.withUnsafeBufferPointer { detector.detect($0) })
        #expect(abs(centsBetween(detected, frequency)) < 1, "detected \(detected) for \(frequency)")
    }

    @Test func detuneIsMeasured() throws {
        var detector = YINPitchDetector(sampleRate: 48_000)
        let target = 110.0 * pow(2, -15.0 / 1200)
        let signal = pluck(frequency: target, sampleRate: 48_000, count: detector.requiredSampleCount)
        let detected = try #require(signal.withUnsafeBufferPointer { detector.detect($0) })
        #expect(abs(NoteReading(frequency: detected).cents - -15) < 1)
    }

    /// Low strings often have a stronger 2nd harmonic than fundamental; must not read an octave high.
    @Test func noOctaveErrorWithStrongSecondHarmonic() throws {
        var detector = YINPitchDetector(sampleRate: 48_000)
        let signal = pluck(frequency: 82.41, sampleRate: 48_000, count: detector.requiredSampleCount,
                           harmonics: [0.5, 1.0, 0.7, 0.4, 0.3])
        let detected = try #require(signal.withUnsafeBufferPointer { detector.detect($0) })
        #expect(NoteReading(frequency: detected).name == "E2")
    }

    @Test func noiseIsNotPitched() {
        var detector = YINPitchDetector(sampleRate: 48_000)
        var generator = SystemRandomNumberGenerator()
        let noise = (0..<detector.requiredSampleCount).map { _ in Float.random(in: -0.3...0.3, using: &generator) }
        #expect(noise.withUnsafeBufferPointer { detector.detect($0) } == nil)
    }

    @Test func analyzerIgnoresSilenceAndTracksStreamedAudio() {
        let sampleRate = 48_000.0
        let analyzer = PitchAnalyzer(sampleRate: sampleRate)
        let silence = [Float](repeating: 0, count: 4800)
        #expect(silence.withUnsafeBufferPointer { analyzer.process($0) } == nil)

        let tone = pluck(frequency: 196, sampleRate: sampleRate, count: 4800 * 6)
        var last: Double?
        for chunk in stride(from: 0, to: tone.count, by: 4800) {
            last = tone[chunk..<chunk + 4800].withUnsafeBufferPointer { analyzer.process($0) }
        }
        #expect(last.map { NoteReading(frequency: $0).name } == "G3")
    }
}
