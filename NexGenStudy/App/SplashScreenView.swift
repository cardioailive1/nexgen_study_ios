import SwiftUI

/// Brief brand screen shown while the stored session is validated.
struct SplashScreenView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            NexGenLogoMark(size: 72)
            Text("NexGen Study")
                .font(AppFont.title())
                .foregroundStyle(AppColor.text)
            Text("Your AI academic companion")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.backgroundGradient.ignoresSafeArea())
    }
}

#Preview {
    SplashScreenView()
}
