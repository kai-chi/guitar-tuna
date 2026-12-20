// Renders the app icon (gauge ticks + tuna) using the app's own TunaShape.
// Built and run by scripts/make_icon.sh.
import AppKit
import SwiftUI

let ink = Color(red: 0x37 / 255, green: 0x42 / 255, blue: 0x4A / 255)
let red = Color(red: 0xB5 / 255, green: 0x33 / 255, blue: 0x2E / 255)

struct GaugeTicks: View {
    var body: some View {
        Canvas { context, size in
            let pivot = CGPoint(x: size.width / 2, y: size.height * 0.78)
            let radius = size.width * 0.40
            for i in 0...10 {
                let angle = Double(-45 + 9 * i) * .pi / 180
                let major = i % 5 == 0
                let inner = radius * (major ? 0.85 : 0.92)
                var path = Path()
                path.move(to: CGPoint(x: pivot.x + radius * sin(angle), y: pivot.y - radius * cos(angle)))
                path.addLine(to: CGPoint(x: pivot.x + inner * sin(angle), y: pivot.y - inner * cos(angle)))
                context.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: major ? 22 : 14, lineCap: .round))
            }
        }
    }
}

struct AppIcon: View {
    var body: some View {
        ZStack {
            Color.white
            GaugeTicks()
                .frame(width: 1024, height: 1024)
                .offset(y: -60)
            ZStack {
                TunaShape().fill(red)
                TunaDetailShape().stroke(.white, style: StrokeStyle(lineWidth: 9, lineCap: .round))
            }
            .frame(width: 680, height: 680 / TunaShape.aspectRatio)
            .offset(y: 190)
        }
        .frame(width: 1024, height: 1024)
    }
}

MainActor.assumeIsolated {
    let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
    let renderer = ImageRenderer(content: AppIcon())
    renderer.scale = 1
    guard let image = renderer.cgImage,
          let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
        fatalError("Rendering failed")
    }
    try! png.write(to: URL(fileURLWithPath: output))
    print("Wrote \(output)")
}
