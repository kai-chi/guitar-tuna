import AVFAudio

/// Owns the audio engine that plays the `ClickRenderer` output.
@MainActor
final class MetronomeAudio {
    let renderer = ClickRenderer()

    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private var connectedSampleRate: Double = 0
    private var pauseTask: Task<Void, Never>?

    var onEngineReset: (() -> Void)?

    init() {
        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onEngineReset?() }
        }
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] note in
            let ended = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
                == AVAudioSession.InterruptionType.ended.rawValue
            MainActor.assumeIsolated { if ended { self?.onEngineReset?() } }
        }
    }

    func start() throws {
        pauseTask?.cancel()
        let sampleRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        if sampleRate != connectedSampleRate || sourceNode == nil {
            engine.stop()
            if let sourceNode {
                engine.detach(sourceNode)
            }
            renderer.prepare(sampleRate: sampleRate)
            let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
            let node = Self.makeSourceNode(renderer: renderer, format: format)
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            sourceNode = node
            connectedSampleRate = sampleRate
        }
        renderer.generation.add(1, ordering: .sequentiallyConsistent)
        renderer.isPlaying.store(true, ordering: .sequentiallyConsistent)
        if !engine.isRunning {
            try engine.start()
        }
    }

    func stop() {
        renderer.isPlaying.store(false, ordering: .sequentiallyConsistent)
        renderer.currentBeat.store(-1, ordering: .relaxed)
        // Let the last click ring out, then release the audio hardware.
        pauseTask?.cancel()
        pauseTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, let self, !self.renderer.isPlaying.load(ordering: .relaxed) else { return }
            self.engine.pause()
        }
    }

    func restartBar() {
        renderer.generation.add(1, ordering: .sequentiallyConsistent)
    }

    /// Built outside the main actor: the render block runs on the real-time audio thread.
    nonisolated private static func makeSourceNode(renderer: ClickRenderer, format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let first = buffers.first?.mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            renderer.render(frameCount: Int(frameCount), into: first)
            for buffer in buffers.dropFirst() {
                buffer.mData?.copyMemory(from: first, byteCount: Int(frameCount) * MemoryLayout<Float>.size)
            }
            return noErr
        }
    }
}
