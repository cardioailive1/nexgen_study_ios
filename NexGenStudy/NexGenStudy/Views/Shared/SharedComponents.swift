import SwiftUI

// MARK: - Theme Colors
extension Color {
    static let background = Color(hex: "0F2645")
    static let surface    = Color(hex: "162E52")
    static let border     = Color(hex: "00C8FF").opacity(0.15)
    static let accent     = Color(hex: "00C8FF")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Splash Screen
struct SplashView: View {
    var body: some View {
        ZStack {
            Color.background.ignoresSafeArea()
            VStack(spacing: 16) {
                HexagonLogo().frame(width: 80, height: 80)
                Text("NexGen Study")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.primary)
                ProgressView()
                    .tint(.accent)
                    .padding(.top, 8)
            }
        }
    }
}

// MARK: - Hexagon Logo
struct HexagonLogo: View {
    var body: some View {
        ZStack {
            // Outer hexagon
            HexagonShape()
                .stroke(Color.accent, lineWidth: 2)
                .background(HexagonShape().fill(Color.accent.opacity(0.1)))

            // Inner hexagon
            HexagonShape()
                .stroke(Color.accent.opacity(0.5), lineWidth: 1)
                .scaleEffect(0.65)

            // Center dot
            Circle()
                .fill(Color.accent)
                .frame(width: 10, height: 10)
        }
    }
}

struct HexagonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        for i in 0..<6 {
            let angle = CGFloat(i) * .pi / 3 - .pi / 6
            let x = center.x + radius * cos(angle)
            let y = center.y + radius * sin(angle)
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
            else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Toast
struct ToastView: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text(message)
                .font(.subheadline.bold())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
    }
}
