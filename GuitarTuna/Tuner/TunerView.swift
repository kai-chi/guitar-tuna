import SwiftUI

struct TunerView: View {
    let model: TunerModel

    @Environment(\.scenePhase) private var scenePhase
    @State private var isVisible = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenTitle("Tuner")

            Spacer(minLength: 8).frame(maxHeight: 23)

            GaugeView(cents: model.reading?.cents ?? 0, inTune: model.isInTune)
                .frame(maxWidth: 430)

            Spacer(minLength: 16).frame(maxHeight: 44)

            switch model.status {
            case .permissionDenied:
                MicrophoneDeniedView()
            case .noInput:
                Text("No microphone available")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.secondaryText)
            case .idle, .listening:
                NoteDisplay(reading: model.reading)
            }

            Spacer(minLength: 0)
        }
        .background(Color.white)
        .onAppear {
            isVisible = true
            Task { await model.start() }
        }
        .onDisappear {
            isVisible = false
            model.stop()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                model.stop()
            case .active where isVisible:
                Task { await model.start() }
            default:
                break
            }
        }
    }
}

/// Large note name with sharp above and octave below, plus the frequency.
private struct NoteDisplay: View {
    let reading: NoteReading?

    var body: some View {
        VStack(spacing: 10) {
            if let reading {
                Text(reading.letter)
                    .font(.system(size: 136, weight: .medium))
                    .tracking(-2)
                    .padding(.trailing, 30)
                    .overlay(alignment: .topTrailing) {
                        Text("♯")
                            .font(.system(size: 44, weight: .medium))
                            .frame(width: 34, alignment: .leading)
                            .opacity(reading.accidental == nil ? 0 : 1)
                            .padding(.top, 18)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        Text(String(reading.octave))
                            .font(.system(size: 38))
                            .frame(width: 34, alignment: .leading)
                            .padding(.bottom, 24)
                    }
                    .foregroundStyle(Theme.accent)
                    .padding(.leading, 30)
                    .accessibilityElement()
                    .accessibilityLabel(spokenName(reading))

                Text(String(format: "%.1f Hz", reading.frequency))
                    .font(.system(size: 34))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink)
            } else {
                VStack(spacing: 18) {
                    ZStack {
                        TunaShape().fill(Theme.downbeatDotOff)
                        TunaDetailShape().stroke(.white, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    }
                    .frame(width: 110, height: 110 / TunaShape.aspectRatio)
                    .accessibilityHidden(true)
                    Text("Play a string")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.secondaryText)
                }
                .frame(height: 162)
            }
        }
    }

    private func spokenName(_ r: NoteReading) -> String {
        "\(r.letter)\(r.accidental == nil ? "" : " sharp") \(r.octave)"
    }
}

private struct MicrophoneDeniedView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 16) {
            Text("Microphone access is off")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.ink)
            Text("The tuner needs the microphone to hear your instrument.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            .font(.system(size: 17, weight: .semibold))
            .tint(Theme.accent)
        }
        .padding(.horizontal, 40)
    }
}
