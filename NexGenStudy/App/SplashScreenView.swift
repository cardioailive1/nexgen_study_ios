import SwiftUI

/// Brief brand screen shown while the stored session is validated.
struct SplashScreenView: View {
    var body: some View {
        VStack(spacing: Spacing.xl) {
            NexGenLogoMark(size: 96, glow: true)
            VStack(spacing: 6) {
                (Text("NexGen ").foregroundColor(.white) + Text("Study").foregroundColor(AppColor.cyan))
                    .font(.system(size: 28, weight: .heavy))
                Eyebrow(text: "Corverxis Technologies", color: Color(hex: 0x8FB0C9))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.navy.ignoresSafeArea())
    }
}

#Preview {
    SplashScreenView()
}
