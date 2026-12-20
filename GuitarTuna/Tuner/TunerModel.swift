import AVFAudio
import Observation
import UIKit

@MainActor
@Observable
final class TunerModel {
    enum Status: Equatable {
        case idle
        case listening
        case permissionDenied
        case noInput
    }

    /// Last detected note. Kept on screen after the string stops ringing.
    private(set) var reading: NoteReading?
    private(set) var status: Status = .idle

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var wantsRunning = false
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.restartIfNeeded() }
        })
        observers.append(center.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] note in
            let ended = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
                == AVAudioSession.InterruptionType.ended.rawValue
            MainActor.assumeIsolated { if ended { self?.restartIfNeeded() } }
        })
    }

    func start() async {
        wantsRunning = true
        guard status != .listening else { return }
        guard await Self.requestMicrophoneAccess() else {
            status = .permissionDenied
            return
        }
        guard wantsRunning else { return }
        startEngine()
    }

    func stop() {
        wantsRunning = false
        stopEngine()
        status = .idle
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func restartIfNeeded() {
        guard wantsRunning, status != .permissionDenied else { return }
        stopEngine()
        startEngine()
    }

    private func startEngine() {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            status = .noInput
            return
        }
        let analyzer = PitchAnalyzer(sampleRate: format.sampleRate)
        let tap = Self.makeTapBlock(analyzer: analyzer) { [weak self] frequency in
            Task { @MainActor in self?.receive(frequency) }
        }
        input.removeTap(onBus: 0)
        // 100 ms is the shortest tap buffer the system supports.
        input.installTap(onBus: 0, bufferSize: AVAudioFrameCount(format.sampleRate / 10), format: format, block: tap)
        do {
            try engine.start()
            status = .listening
            UIApplication.shared.isIdleTimerDisabled = true
        } catch {
            input.removeTap(onBus: 0)
            status = .noInput
        }
    }

    private func stopEngine() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    private func receive(_ frequency: Double?) {
        guard wantsRunning, let frequency else { return }
        reading = NoteReading(frequency: frequency)
    }

    /// Built outside the main actor so the block is not tied to it:
    /// it runs on the audio tap thread.
    nonisolated private static func makeTapBlock(
        analyzer: PitchAnalyzer,
        onResult: @escaping @Sendable (Double?) -> Void
    ) -> AVAudioNodeTapBlock {
        { buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let samples = UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))
            onResult(analyzer.process(samples))
        }
    }

    private static func requestMicrophoneAccess() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: return true
        case .denied: return false
        default: return await AVAudioApplication.requestRecordPermission()
        }
    }
}
