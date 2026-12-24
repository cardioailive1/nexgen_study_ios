import SwiftUI

/// The Corverxis brand mark: three nested hexagons joined at the corners, with
/// node dots and a cyan ring at the centre. Drawn in code so it stays sharp at
/// any size and needs no image asset.
struct NexGenLogoMark: View {
    var size: CGFloat = 64
    /// Adds a soft cyan glow, for large hero uses.
    var glow: Bool = false

    var body: some View {
        Canvas { context, canvasSize in
            let s = min(canvasSize.width, canvasSize.height) / 100
            let centre = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let cyan = AppColor.cyan
            let outer = Self.hexagon(radius: 44 * s, centre: centre)
            let middle = Self.hexagon(radius: 30 * s, centre: centre)
            let inner = Self.hexagon(radius: 17 * s, centre: centre)

            context.fill(Self.path(outer), with: .color(cyan.opacity(0.08)))
            context.stroke(Self.path(outer), with: .color(cyan), lineWidth: 2.6 * s)
            context.stroke(Self.path(middle), with: .color(cyan.opacity(0.7)), lineWidth: 1.6 * s)
            context.fill(Self.path(inner), with: .color(cyan.opacity(0.10)))
            context.stroke(Self.path(inner), with: .color(cyan.opacity(0.55)), lineWidth: 1.2 * s)

            var spokes = Path()
            for (a, b) in zip(outer, middle) { spokes.move(to: a); spokes.addLine(to: b) }
            for p in inner { spokes.move(to: centre); spokes.addLine(to: p) }
            context.stroke(spokes, with: .color(cyan.opacity(0.5)), lineWidth: 1.1 * s)

            for p in outer { context.fill(Self.dot(p, 4 * s), with: .color(cyan)) }
            for p in middle { context.fill(Self.dot(p, 2.2 * s), with: .color(cyan)) }
            context.fill(Self.dot(centre, 7 * s), with: .color(cyan))
            context.fill(Self.dot(centre, 3.8 * s), with: .color(AppColor.navy))
            context.fill(Self.dot(centre, 1.7 * s), with: .color(cyan))
        }
        .frame(width: size, height: size)
        .shadow(color: glow ? AppColor.cyan.opacity(0.35) : .clear, radius: size * 0.18)
        .accessibilityHidden(true)
    }

    private static func hexagon(radius: CGFloat, centre: CGPoint) -> [CGPoint] {
        [-90.0, -30, 30, 90, 150, 210].map { (degrees: Double) -> CGPoint in
            let r = degrees * .pi / 180
            return CGPoint(x: centre.x + radius * CGFloat(cos(r)), y: centre.y + radius * CGFloat(sin(r)))
        }
    }

    private static func path(_ points: [CGPoint]) -> Path {
        var p = Path()
        p.addLines(points)
        p.closeSubpath()
        return p
    }

    private static func dot(_ p: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
    }
}

/// The mark next to the "NexGen Study" wordmark and a small "CORVERXIS" line.
struct NexGenWordmark: View {
    var markSize: CGFloat = 30
    var titleSize: CGFloat = 17

    var body: some View {
        HStack(spacing: 10) {
            NexGenLogoMark(size: markSize)
            VStack(alignment: .leading, spacing: 3) {
                (Text("NexGen ").foregroundColor(.white) + Text("Study").foregroundColor(AppColor.cyan))
                    .font(.system(size: titleSize, weight: .heavy))
                Text("CORVERXIS")
                    .font(.system(size: max(8, titleSize * 0.5), weight: .medium, design: .monospaced))
                    .tracking(2.4)
                    .foregroundStyle(Color(hex: 0x6F9CBD))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("NexGen Study by Corverxis")
    }
}

#Preview {
    ZStack {
        AppColor.navy.ignoresSafeArea()
        VStack(spacing: 24) {
            NexGenLogoMark(size: 120, glow: true)
            NexGenWordmark()
        }
    }
}
