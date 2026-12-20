import SwiftUI

struct MetronomeView: View {
    @Bindable var model: MetronomeModel
    @State private var showsSignatureSheet = false
    @State private var showsTempoEntry = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenTitle("Metronome")

            Spacer(minLength: 16).frame(maxHeight: 64)

            TimelineView(.animation(paused: !model.isPlaying)) { _ in
                BeatDots(signature: model.signature, activeBeat: model.currentBeat)
            }

            Spacer(minLength: 16).frame(maxHeight: 44)

            Button {
                showsTempoEntry = true
            } label: {
                VStack(spacing: 6) {
                    Text(String(model.bpm))
                        .font(.system(size: 112, weight: .medium))
                        .tracking(-3)
                        .monospacedDigit()
                        .foregroundStyle(Theme.ink)
                        .contentTransition(.numericText(value: Double(model.bpm)))
                    Text("BPM")
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(2)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .buttonStyle(PressableStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Edit tempo")
            .accessibilityValue("\(model.bpm) BPM")
            .accessibilityAddTraits(.isButton)
            .sheet(isPresented: $showsTempoEntry) {
                TempoKeypad(current: model.bpm) { model.bpm = $0 }
            }

            Spacer(minLength: 16).frame(maxHeight: 40)

            TempoControls(bpm: $model.bpm)

            Spacer(minLength: 16).frame(maxHeight: 40)

            SignatureChips(model: model, showsSheet: $showsSignatureSheet)

            Spacer(minLength: 20).frame(maxHeight: 52)

            HStack(spacing: 28) {
                Button("TAP") { model.tap() }
                    .buttonStyle(TapButtonStyle())
                    .accessibilityLabel("Tap tempo")

                Button(action: model.togglePlayback) {
                    Image(systemName: model.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .offset(x: model.isPlaying ? 0 : 2)
                        .frame(width: 80, height: 80)
                        .background(Circle().fill(Theme.accent))
                        .foregroundStyle(.white)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(model.isPlaying ? "Stop" : "Start")
            }

            Spacer(minLength: 0)
        }
        .background(Color.white)
        .sheet(isPresented: $showsSignatureSheet) {
            TimeSignatureSheet(model: model)
        }
    }
}

private struct BeatDots: View {
    let signature: TimeSignature
    let activeBeat: Int

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<signature.beats, id: \.self) { beat in
                let accented = signature.accents.contains(beat)
                let active = beat == activeBeat
                Circle()
                    .fill(color(beat: beat, active: active))
                    .frame(width: accented ? 18 : 13, height: accented ? 18 : 13)
            }
        }
        .frame(height: 18)
        .accessibilityHidden(true)
    }

    private func color(beat: Int, active: Bool) -> Color {
        switch (beat == 0, active) {
        case (true, true): Theme.accent
        case (false, true): Theme.ink
        case (true, false): Theme.downbeatDotOff
        case (false, false): Theme.dotOff
        }
    }
}

private struct TempoControls: View {
    @Binding var bpm: Int

    var body: some View {
        HStack(spacing: 14) {
            Button { bpm -= 1 } label: {
                Image(systemName: "minus")
            }
            .buttonStyle(CircleOutlineStyle())
            .buttonRepeatBehavior(.enabled)
            .accessibilityLabel("Slower")

            Slider(
                value: Binding(
                    get: { Double(bpm) },
                    set: { bpm = Int($0.rounded()) }
                ),
                in: Double(MetronomeModel.tempoRange.lowerBound)...Double(MetronomeModel.tempoRange.upperBound),
                step: 1
            )
            .tint(Theme.accent)
            .accessibilityLabel("Tempo")
            .accessibilityValue("\(bpm) BPM")

            Button { bpm += 1 } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(CircleOutlineStyle())
            .buttonRepeatBehavior(.enabled)
            .accessibilityLabel("Faster")
        }
        .padding(.horizontal, 24)
    }
}

private struct SignatureChips: View {
    let model: MetronomeModel
    @Binding var showsSheet: Bool

    var body: some View {
        let moreSelected = !TimeSignature.quickPicks.contains(model.signature)
        HStack(spacing: 6) {
            ForEach(TimeSignature.quickPicks) { signature in
                Chip(label: signature.label, selected: signature == model.signature) {
                    model.signature = signature
                }
            }
            Chip(label: moreSelected ? model.signature.label : "•••", selected: moreSelected) {
                showsSheet = true
            }
            .accessibilityLabel("More time signatures")
            .accessibilityValue(moreSelected ? model.signature.label : "")
        }
        .padding(.horizontal, 24)
    }
}

private struct Chip: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(RoundedRectangle(cornerRadius: 10).fill(selected ? Theme.ink : Theme.chip))
                .foregroundStyle(selected ? .white : Theme.ink)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Button styles

/// Slight fade while pressed, no default tinting.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Rectangle())
    }
}

private struct CircleOutlineStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 20, weight: .medium))
            .foregroundStyle(Theme.ink)
            .frame(width: 52, height: 52)
            .background(Circle().fill(configuration.isPressed ? Theme.chip : .white))
            .overlay(Circle().strokeBorder(Theme.controlBorder, lineWidth: 1.5))
            .contentShape(Circle())
    }
}

private struct TapButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .tracking(1.5)
            .foregroundStyle(Theme.ink)
            .frame(width: 104, height: 64)
            .background(Capsule().fill(configuration.isPressed ? Theme.chip : .white))
            .overlay(Capsule().strokeBorder(Theme.controlBorder, lineWidth: 1.5))
            .contentShape(Capsule())
    }
}
