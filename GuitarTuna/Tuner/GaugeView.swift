import SwiftUI

/// Analog needle gauge covering -50...+50 cents across 90°.
/// Geometry is defined on a 390 × 240 canvas and scaled to the available width.
struct GaugeView: View {
    var cents: Double
    /// Shows a small tuna above the centre tick.
    var inTune: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phrase = Self.phrases[0]

    /// What the tuna says when you hit the note. A new one is picked each time.
    private static let phrases = ["In tuna!", "In tuna!", "Fin-tastic!", "Reel good!", "Tuna-rific!"]

    private static let designSize = CGSize(width: 390, height: 240)
    private static let pivotY: CGFloat = 222
    private static let radius: CGFloat = 200
    private static let degreesPerCent = 0.9

    var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / Self.designSize.width
            let pivot = CGPoint(x: geo.size.width / 2, y: Self.pivotY * scale)

            ZStack {
                Canvas { context, _ in
                    for i in 0...10 {
                        let angle = Angle.degrees(Double(-45 + 9 * i)).radians
                        let major = i % 5 == 0
                        let outer = Self.radius * scale
                        let inner = (Self.radius - (major ? 20 : 10)) * scale
                        var path = Path()
                        path.move(to: point(pivot, outer, angle))
                        path.addLine(to: point(pivot, inner, angle))
                        context.stroke(path, with: .color(Theme.ink), lineWidth: (major ? 1.8 : 1.2) * scale)
                    }
                }

                Path { path in
                    path.move(to: pivot)
                    path.addLine(to: CGPoint(x: pivot.x, y: pivot.y - (Self.radius + 1) * scale))
                }
                .stroke(Theme.ink, style: StrokeStyle(lineWidth: 1.6 * scale, lineCap: .round))
                .rotationEffect(
                    .degrees(min(max(cents, -50), 50) * Self.degreesPerCent),
                    anchor: UnitPoint(x: 0.5, y: pivot.y / geo.size.height)
                )
                .animation(.interpolatingSpring(stiffness: 140, damping: 20), value: cents)

                Circle()
                    .fill(Theme.ink)
                    .frame(width: 11 * scale, height: 11 * scale)
                    .position(pivot)

                // The "in tune" tuna: rises in just above the centre tick
                // and says something through a speech bubble.
                let fishWidth = 46 * scale
                TunaShape()
                    .fill(Theme.accent)
                    .frame(width: fishWidth, height: fishWidth / TunaShape.aspectRatio)
                    .overlay(alignment: .topLeading) {
                        SpeechBubble(text: phrase)
                            .offset(x: fishWidth + 4 * scale, y: -22 * scale)
                            .scaleEffect(inTune || reduceMotion ? 1 : 0.5, anchor: .bottomLeading)
                            .opacity(inTune ? 1 : 0)
                            .animation(.spring(duration: 0.35, bounce: 0.4).delay(inTune ? 0.15 : 0), value: inTune)
                    }
                    .position(x: pivot.x, y: 2 * scale)
                    .offset(y: inTune || reduceMotion ? 0 : 8 * scale)
                    .scaleEffect(inTune || reduceMotion ? 1 : 0.85)
                    .opacity(inTune ? 1 : 0)
                    .animation(.spring(duration: 0.4, bounce: 0.35), value: inTune)
            }
        }
        .aspectRatio(Self.designSize.width / Self.designSize.height, contentMode: .fit)
        .onChange(of: inTune) { _, nowInTune in
            if nowInTune, let next = Self.phrases.randomElement() {
                phrase = next
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Tuning gauge")
        .accessibilityValue("\(Int(cents.rounded())) cents\(inTune ? ", in tune" : "")")
    }

    private func point(_ pivot: CGPoint, _ r: CGFloat, _ angle: Double) -> CGPoint {
        CGPoint(x: pivot.x + r * sin(angle), y: pivot.y - r * cos(angle))
    }
}

/// Small comic-style bubble with a tail pointing down-left, toward the tuna's mouth.
private struct SpeechBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(BubbleShape().fill(.white))
            .overlay(BubbleShape().stroke(Theme.accent.opacity(0.4), lineWidth: 1))
            .fixedSize()
    }
}

private struct BubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let body = Path(roundedRect: rect, cornerRadius: min(10, rect.height / 2))
        var tail = Path()
        tail.move(to: CGPoint(x: rect.minX + 7, y: rect.maxY - 1))
        tail.addLine(to: CGPoint(x: rect.minX - 3, y: rect.maxY + 6))
        tail.addLine(to: CGPoint(x: rect.minX + 16, y: rect.maxY - 1))
        tail.closeSubpath()
        return body.union(tail)
    }
}
