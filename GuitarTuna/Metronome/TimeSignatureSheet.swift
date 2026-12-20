import SwiftUI

struct TimeSignatureSheet: View {
    @Bindable var model: MetronomeModel
    @Environment(\.dismiss) private var dismiss

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Time signature")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.black)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Done") { dismiss() }
                    .font(.system(size: 17, weight: .semibold))
                    .tint(Theme.accent)
            }
            .frame(height: 44)

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(TimeSignature.all) { signature in
                    SignatureCircle(signature: signature, selected: signature == model.signature) {
                        model.signature = signature
                    }
                }
            }
            .padding(.top, 12)

            Text("SUBDIVISION")
                .font(.system(size: 13, weight: .semibold))
                .tracking(1)
                .foregroundStyle(Theme.secondaryText)
                .padding(.top, 28)

            SubdivisionPicker(selection: $model.subdivision)
                .padding(.top, 10)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .presentationDetents([.height(420)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(22)
        .presentationBackground(.white)
    }
}

private struct SignatureCircle: View {
    let signature: TimeSignature
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: -7) {
                Text(String(signature.beats))
                Text(String(signature.unit))
            }
            .font(.system(size: 27, weight: .bold, design: .serif))
            .foregroundStyle(selected ? .white : Theme.ink)
            .frame(width: 68, height: 68)
            .background(Circle().fill(selected ? Theme.accent : Theme.chip))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(signature.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct SubdivisionPicker: View {
    @Binding var selection: Subdivision

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Subdivision.allCases) { option in
                let selected = option == selection
                Button { selection = option } label: {
                    NoteGroupShape(notes: option.rawValue)
                        .fill(selected ? Color(hex: 0x1C2328) : Theme.secondaryText)
                        .frame(width: 48, height: 32)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(selected ? Color.white : Color.clear)
                                .shadow(color: .black.opacity(selected ? 0.12 : 0), radius: 1.5, y: 1)
                        )
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(option.accessibilityName)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chip))
    }
}

/// One to four beamed notes: quarter, eighths, triplet, sixteenths.
/// Drawn on a 48 × 32 grid and scaled to fit.
struct NoteGroupShape: Shape {
    let notes: Int

    private struct Spec {
        let heads: [CGFloat]
        let headSize: CGSize
        let stems: [CGFloat]
        let stemWidth: CGFloat
        let beams: [CGRect]
    }

    private var spec: Spec {
        switch notes {
        case 2:
            Spec(heads: [13, 31], headSize: CGSize(width: 10.4, height: 7.6),
                 stems: [17, 35], stemWidth: 1.8,
                 beams: [CGRect(x: 17, y: 4, width: 19.8, height: 3.6)])
        case 3:
            Spec(heads: [8, 22, 36], headSize: CGSize(width: 9.6, height: 7),
                 stems: [11.8, 25.8, 39.8], stemWidth: 1.7,
                 beams: [CGRect(x: 11.8, y: 4, width: 29.7, height: 3.4)])
        case 4:
            Spec(heads: [6, 17, 28, 39], headSize: CGSize(width: 8.4, height: 6.4),
                 stems: [9.4, 20.4, 31.4, 42.4], stemWidth: 1.6,
                 beams: [CGRect(x: 9.4, y: 4, width: 34.6, height: 3),
                         CGRect(x: 9.4, y: 9, width: 34.6, height: 3)])
        default:
            Spec(heads: [21], headSize: CGSize(width: 10.4, height: 7.6),
                 stems: [25], stemWidth: 1.8, beams: [])
        }
    }

    func path(in rect: CGRect) -> Path {
        let s = spec
        var path = Path()
        for x in s.heads {
            let head = Path(ellipseIn: CGRect(
                x: -s.headSize.width / 2, y: -s.headSize.height / 2,
                width: s.headSize.width, height: s.headSize.height
            ))
            path.addPath(head, transform: CGAffineTransform(translationX: x, y: 26).rotated(by: -22 * .pi / 180))
        }
        for x in s.stems {
            path.addRect(CGRect(x: x, y: 4, width: s.stemWidth, height: 22))
        }
        for beam in s.beams {
            path.addRect(beam)
        }
        return path.applying(
            CGAffineTransform(translationX: rect.minX, y: rect.minY)
                .scaledBy(x: rect.width / 48, y: rect.height / 32)
        )
    }
}
