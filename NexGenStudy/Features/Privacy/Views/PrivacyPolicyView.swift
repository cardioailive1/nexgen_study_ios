import SwiftUI

/// Renders the privacy disclosure from the backend (Apple guideline 5.1.1(i)).
struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var notice: PrivacyNotice?
    @State private var errorMessage: String?

    private let service = ComplianceAPIService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    if let notice {
                        content(notice)
                    } else if let errorMessage {
                        InlineErrorBanner(message: errorMessage)
                    } else {
                        ProgressView().tint(AppColor.accent)
                    }
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Privacy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() }.foregroundStyle(AppColor.cyan) } }
            .brandNavigationBar(showsThemeToggle: false)
            .task { await load() }
        }
    }

    @ViewBuilder
    private func content(_ notice: PrivacyNotice) -> some View {
        section("Data Controller", notice.dataController)
        section("Contact", notice.contact)
        section("Governing Law", notice.governingLaw)
        section("Last Updated", notice.lastUpdated)

        Text("Your Rights").font(AppFont.headline()).foregroundStyle(AppColor.text)
        ForEach(notice.rights, id: \.self) { right in
            Text("• \(right)").font(AppFont.caption()).foregroundStyle(AppColor.dim)
        }

        Text("Data Shared With").font(AppFont.headline()).foregroundStyle(AppColor.text)
        ForEach(notice.thirdParties) { party in
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(party.name).font(AppFont.callout()).foregroundStyle(AppColor.text)
                Text("\(party.purpose) — \(party.dataShared)")
                    .font(AppFont.caption()).foregroundStyle(AppColor.muted)
            }
            .padding(Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
        }
    }

    private func section(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title.uppercased()).font(AppFont.caption()).foregroundStyle(AppColor.muted)
            Text(value).font(AppFont.callout()).foregroundStyle(AppColor.text)
        }
    }

    private func load() async {
        do { notice = try await service.privacyNotice() }
        catch { errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn't load the privacy notice." }
    }
}
