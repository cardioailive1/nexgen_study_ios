import SwiftUI

/// In-app account deletion (App Store guideline 5.1.1(v)).
struct DeleteAccountView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @Environment(\.dismiss) private var dismiss

    @State private var confirmation = ""
    @State private var isDeleting = false
    @State private var errorMessage: String?

    private let service = ComplianceAPIService()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Text("Delete your account")
                    .font(AppFont.title())
                    .foregroundStyle(AppColor.text)
                Text("This anonymises your data immediately and permanently removes it within 30 days. This cannot be undone.")
                    .font(AppFont.callout())
                    .foregroundStyle(AppColor.dim)

                if let errorMessage { InlineErrorBanner(message: errorMessage) }

                CustomTextField(title: "Type DELETE to confirm", placeholder: "DELETE", text: $confirmation)

                Button(role: .destructive) {
                    Task { await delete() }
                } label: {
                    HStack {
                        if isDeleting { ProgressView().tint(.white) }
                        Text("Delete Account").fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.md)
                    .background(AppColor.danger)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                }
                .disabled(confirmation != "DELETE" || isDeleting)

                Button("Cancel") { dismiss() }
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
                    .frame(maxWidth: .infinity)

                Spacer()
            }
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func delete() async {
        errorMessage = nil
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await service.deleteAccount()
            await authManager.signOut()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn't delete the account."
        }
    }
}
