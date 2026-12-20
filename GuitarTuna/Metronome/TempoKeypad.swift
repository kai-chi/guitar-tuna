import SwiftUI

/// Full keypad for typing an exact tempo. The current tempo shows in grey until
/// the first digit is pressed. OK is disabled while the typed value is out of range.
struct TempoKeypad: View {
    let current: Int
    let onCommit: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var entry = ""

    private static let keySize: CGFloat = 76
    private static let columnSpacing: CGFloat = 28
    private static var keypadWidth: CGFloat { keySize * 3 + columnSpacing * 2 }

    private enum Key: Hashable {
        case digit(Int), delete, clear
    }

    private let rows: [[Key]] = [
        [.digit(1), .digit(2), .digit(3)],
        [.digit(4), .digit(5), .digit(6)],
        [.digit(7), .digit(8), .digit(9)],
        [.delete, .digit(0), .clear],
    ]

    private var isValid: Bool {
        guard let value = Int(entry) else { return entry.isEmpty }
        return MetronomeModel.tempoRange.contains(value)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Theme.chip))
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Cancel")
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)

            Spacer(minLength: 0).frame(maxHeight: 16)

            VStack(spacing: 6) {
                Text(entry.isEmpty ? String(current) : entry)
                    .font(.system(size: 112, weight: .medium))
                    .tracking(-3)
                    .monospacedDigit()
                    .foregroundStyle(entry.isEmpty ? Theme.controlBorder : Theme.ink)
                Text("BPM · \(MetronomeModel.tempoRange.lowerBound)–\(MetronomeModel.tempoRange.upperBound)")
                    .font(.system(size: 15, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(isValid ? Theme.secondaryText : Theme.accent)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("New tempo")
            .accessibilityValue(entry.isEmpty ? "\(current) BPM, unchanged" : "\(entry) BPM")

            Spacer(minLength: 16).frame(maxHeight: 40)

            Grid(horizontalSpacing: Self.columnSpacing, verticalSpacing: 16) {
                ForEach(rows, id: \.self) { row in
                    GridRow {
                        ForEach(row, id: \.self) { key in
                            keyButton(key)
                        }
                    }
                }
            }

            Spacer(minLength: 16).frame(maxHeight: 32)

            Button(action: commit) {
                Text("OK")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: Self.keypadWidth, height: 56)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.accent))
            }
            .buttonStyle(PressableStyle())
            .disabled(!isValid)
            .opacity(isValid ? 1 : 0.4)

            Spacer(minLength: 16)
        }
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
        .sensoryFeedback(.selection, trigger: entry)
    }

    @ViewBuilder
    private func keyButton(_ key: Key) -> some View {
        Button { press(key) } label: {
            Group {
                switch key {
                case .digit(let d):
                    Text(String(d)).font(.system(size: 32))
                case .delete:
                    Image(systemName: "delete.left").font(.system(size: 22, weight: .medium))
                case .clear:
                    Text("CL").font(.system(size: 22, weight: .medium))
                }
            }
            .foregroundStyle(Theme.ink)
            .frame(width: Self.keySize, height: Self.keySize)
            .background(Circle().fill(Theme.chip))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(accessibilityName(key))
    }

    private func press(_ key: Key) {
        switch key {
        case .digit(let d):
            guard entry.count < 3, !(entry.isEmpty && d == 0) else { return }
            entry.append(String(d))
        case .delete:
            if !entry.isEmpty { entry.removeLast() }
        case .clear:
            entry = ""
        }
    }

    private func commit() {
        if let value = Int(entry), isValid {
            onCommit(value)
        }
        dismiss()
    }

    private func accessibilityName(_ key: Key) -> String {
        switch key {
        case .digit(let d): String(d)
        case .delete: "Delete"
        case .clear: "Clear"
        }
    }
}
