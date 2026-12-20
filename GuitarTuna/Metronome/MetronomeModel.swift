import Observation
import QuartzCore

@MainActor
@Observable
final class MetronomeModel {
    nonisolated static let tempoRange = 30...500

    var bpm: Int {
        didSet {
            let clamped = min(max(bpm, Self.tempoRange.lowerBound), Self.tempoRange.upperBound)
            if clamped != bpm { bpm = clamped }
            audio.renderer.bpmMilli.store(bpm * 1000, ordering: .relaxed)
            defaults.set(bpm, forKey: Keys.bpm)
        }
    }

    var signature: TimeSignature {
        didSet {
            pushSignature()
            if isPlaying { audio.restartBar() }
            defaults.set(signature.label, forKey: Keys.signature)
        }
    }

    var subdivision: Subdivision {
        didSet {
            audio.renderer.subdivision.store(subdivision.rawValue, ordering: .relaxed)
            if isPlaying { audio.restartBar() }
            defaults.set(subdivision.rawValue, forKey: Keys.subdivision)
        }
    }

    private(set) var isPlaying = false

    /// Beat being heard right now, or -1. Read it from a TimelineView; it is not observable.
    var currentBeat: Int {
        isPlaying ? audio.renderer.currentBeat.load(ordering: .relaxed) : -1
    }

    @ObservationIgnored private let audio = MetronomeAudio()
    @ObservationIgnored private var tapTempo = TapTempo()
    @ObservationIgnored private let defaults = UserDefaults.standard

    private enum Keys {
        static let bpm = "metronome.bpm"
        static let signature = "metronome.signature"
        static let subdivision = "metronome.subdivision"
    }

    init() {
        let storedBPM = defaults.integer(forKey: Keys.bpm)
        bpm = Self.tempoRange.contains(storedBPM) ? storedBPM : 120
        signature = defaults.string(forKey: Keys.signature).flatMap(TimeSignature.named) ?? .common
        subdivision = Subdivision(rawValue: defaults.integer(forKey: Keys.subdivision)) ?? .none

        audio.renderer.bpmMilli.store(bpm * 1000, ordering: .relaxed)
        audio.renderer.subdivision.store(subdivision.rawValue, ordering: .relaxed)
        pushSignature()
        audio.onEngineReset = { [weak self] in self?.resumeAfterReset() }
    }

    func togglePlayback() {
        isPlaying ? stop() : start()
    }

    func tap() {
        if let tapped = tapTempo.tap(at: CACurrentMediaTime()) {
            bpm = tapped
        }
    }

    private func start() {
        do {
            try audio.start()
            isPlaying = true
        } catch {
            print("Metronome failed to start: \(error)")
            isPlaying = false
        }
    }

    private func stop() {
        audio.stop()
        isPlaying = false
    }

    /// Route changes (headphones, Bluetooth) and interruptions stop the engine.
    private func resumeAfterReset() {
        guard isPlaying else { return }
        start()
    }

    private func pushSignature() {
        audio.renderer.beatsPerBar.store(signature.beats, ordering: .relaxed)
        audio.renderer.accentMask.store(signature.accentMask, ordering: .relaxed)
    }
}
