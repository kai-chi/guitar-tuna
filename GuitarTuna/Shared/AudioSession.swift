import AVFAudio

/// One shared audio session for both features: the tuner records, the metronome plays.
/// `.defaultToSpeaker` keeps clicks on the loudspeaker instead of the earpiece, and
/// `.mixWithOthers` lets you play along with music from another app.
enum AudioSession {
    static func configure() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.defaultToSpeaker, .allowBluetoothA2DP, .mixWithOthers]
            )
            try session.setActive(true)
        } catch {
            print("Audio session setup failed: \(error)")
        }
    }
}
