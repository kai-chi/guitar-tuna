import SwiftUI

/// Side view of a tuna facing right, drawn on a 120 × 72 grid.
/// The eye is cut out.
struct TunaShape: Shape {
    static let aspectRatio: CGFloat = 120.0 / 72.0

    func path(in rect: CGRect) -> Path {
        var p = Path()
        var parts: [Path] = []
        // Body + crescent tail.
        p.move(to: CGPoint(x: 118, y: 38))                       // snout
        p.addCurve(to: CGPoint(x: 70, y: 14), control1: CGPoint(x: 108, y: 22), control2: CGPoint(x: 90, y: 14))
        p.addCurve(to: CGPoint(x: 22, y: 34), control1: CGPoint(x: 48, y: 14), control2: CGPoint(x: 32, y: 26))
        p.addCurve(to: CGPoint(x: 3, y: 9), control1: CGPoint(x: 16, y: 26), control2: CGPoint(x: 8, y: 16))   // upper lobe
        p.addQuadCurve(to: CGPoint(x: 3, y: 67), control: CGPoint(x: 20, y: 38))                                 // trailing edge
        p.addCurve(to: CGPoint(x: 22, y: 42), control1: CGPoint(x: 8, y: 60), control2: CGPoint(x: 16, y: 50))  // lower lobe
        p.addCurve(to: CGPoint(x: 70, y: 60), control1: CGPoint(x: 32, y: 50), control2: CGPoint(x: 48, y: 60))
        p.addCurve(to: CGPoint(x: 118, y: 38), control1: CGPoint(x: 94, y: 60), control2: CGPoint(x: 110, y: 50))
        p.closeSubpath()
        parts.append(p)
        p = Path()

        // Second dorsal and anal fins (tall, swept back).
        p.move(to: CGPoint(x: 58, y: 16))
        p.addQuadCurve(to: CGPoint(x: 40, y: 1), control: CGPoint(x: 50, y: 4))
        p.addQuadCurve(to: CGPoint(x: 46, y: 20), control: CGPoint(x: 42, y: 12))
        p.closeSubpath()
        p.move(to: CGPoint(x: 58, y: 58))
        p.addQuadCurve(to: CGPoint(x: 40, y: 71), control: CGPoint(x: 50, y: 69))
        p.addQuadCurve(to: CGPoint(x: 46, y: 54), control: CGPoint(x: 42, y: 62))
        p.closeSubpath()

        // Finlets along the back and belly.
        for x in [36.0, 30.0, 25.0] {
            let topY = 20 + (40 - x) * 0.55
            p.move(to: CGPoint(x: x + 3, y: topY + 3))
            p.addLine(to: CGPoint(x: x - 2, y: topY - 2.5))
            p.addLine(to: CGPoint(x: x - 1, y: topY + 4))
            p.closeSubpath()
            let bottomY = 72 - topY
            p.move(to: CGPoint(x: x + 3, y: bottomY - 3))
            p.addLine(to: CGPoint(x: x - 2, y: bottomY + 2.5))
            p.addLine(to: CGPoint(x: x - 1, y: bottomY - 4))
            p.closeSubpath()
        }

        parts.append(p)

        var silhouette = parts.dropFirst().reduce(parts[0]) { $0.union($1) }
        // Eye (hole).
        silhouette = silhouette.subtracting(Path(ellipseIn: CGRect(x: 101, y: 30, width: 6, height: 6)))
        p = silhouette

        let scale = min(rect.width / 120, rect.height / 72)
        let dx = rect.minX + (rect.width - 120 * scale) / 2
        let dy = rect.minY + (rect.height - 72 * scale) / 2
        return p.applying(CGAffineTransform(translationX: dx, y: dy).scaledBy(x: scale, y: scale))
    }
}

/// Pectoral fin and gill line, drawn as strokes on top of the silhouette.
struct TunaDetailShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 94, y: 26))                       // gill arc
        p.addQuadCurve(to: CGPoint(x: 92, y: 50), control: CGPoint(x: 86, y: 38))
        p.move(to: CGPoint(x: 86, y: 40))                       // pectoral fin
        p.addQuadCurve(to: CGPoint(x: 62, y: 44), control: CGPoint(x: 74, y: 38))
        let scale = min(rect.width / 120, rect.height / 72)
        let dx = rect.minX + (rect.width - 120 * scale) / 2
        let dy = rect.minY + (rect.height - 72 * scale) / 2
        return p.applying(CGAffineTransform(translationX: dx, y: dy).scaledBy(x: scale, y: scale))
    }
}
