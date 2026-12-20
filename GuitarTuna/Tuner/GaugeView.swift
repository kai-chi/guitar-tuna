import SwiftUI

/// Analog needle gauge covering -50...+50 cents across 90°.
/// Geometry is defined on a 390 × 240 canvas and scaled to the available width.
struct GaugeView: View {
    var cents: Double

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
            }
        }
        .aspectRatio(Self.designSize.width / Self.designSize.height, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Tuning gauge")
        .accessibilityValue("\(Int(cents.rounded())) cents")
    }

    private func point(_ pivot: CGPoint, _ r: CGFloat, _ angle: Double) -> CGPoint {
        CGPoint(x: pivot.x + r * sin(angle), y: pivot.y - r * cos(angle))
    }
}
