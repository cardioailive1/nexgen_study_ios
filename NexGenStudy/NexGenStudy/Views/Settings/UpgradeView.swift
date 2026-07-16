import SwiftUI

struct UpgradeView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authManager: AuthManager
    @State private var isLoading = false
    @State private var selectedPlan = "scholar"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    VStack(spacing: 6) {
                        Text("Upgrade NexGen Study")
                            .font(.title2.bold())
                        Text("Cancel anytime · Student pricing")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 20)

                    // Plans
                    VStack(spacing: 12) {
                        PlanCard(
                            name: "Trial",
                            price: "$0",
                            period: "7 days",
                            color: .secondary,
                            features: [
                                "3 AI outputs/day",
                                "All 8 tools",
                                "PDF export",
                                "Flashcard sets"
                            ],
                            isSelected: false,
                            isCurrent: authManager.user?.plan == "TRIAL"
                        ) { }

                        PlanCard(
                            name: "Scholar",
                            price: "$29",
                            period: "month",
                            color: .accent,
                            features: [
                                "Unlimited AI outputs",
                                "All 8 tools",
                                "Real .pptx presentations",
                                "Word document export",
                                "Priority generation"
                            ],
                            isSelected: selectedPlan == "scholar",
                            isCurrent: authManager.user?.plan == "SCHOLAR",
                            badge: "MOST POPULAR"
                        ) { selectedPlan = "scholar" }

                        PlanCard(
                            name: "Researcher",
                            price: "$59",
                            period: "month",
                            color: Color(hex: "9B79FF"),
                            features: [
                                "Everything in Scholar",
                                "NexGen Notebook AI",
                                "Upload & analyse documents",
                                "Extended context window",
                                "Doctoral-level research"
                            ],
                            isSelected: selectedPlan == "researcher",
                            isCurrent: authManager.user?.plan == "RESEARCHER"
                        ) { selectedPlan = "researcher" }
                    }
                    .padding(.horizontal)

                    // Subscribe button
                    if authManager.user?.plan != "RESEARCHER" {
                        Button {
                            Task { await subscribe() }
                        } label: {
                            HStack {
                                if isLoading { ProgressView().tint(Color.background) }
                                Text(isLoading ? "Opening checkout..." : "Subscribe to \(selectedPlan.capitalized)")
                                    .fontWeight(.bold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.accent)
                            .foregroundStyle(Color.background)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(isLoading)
                        .padding(.horizontal)
                    }

                    Text("Secure payment via Stripe · Cancel anytime in Account settings")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .padding(.bottom, 30)
                }
            }
            .background(Color.background)
            .navigationTitle("Upgrade")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    func subscribe() async {
        isLoading = true
        defer { isLoading = false }

        // Try backend checkout URL first
        if let url = try? await APIService.shared.checkoutURL(plan: selectedPlan),
           let checkoutURL = URL(string: url) {
            await UIApplication.shared.open(checkoutURL)
            return
        }

        // Fallback to direct Stripe links
        let links = [
            "scholar":    "https://buy.stripe.com/14A9AT9p83rfbDddjI1oI0k",
            "researcher": "https://buy.stripe.com/dRm7sL7h09PDePpa7w1oI0l"
        ]
        if let link = links[selectedPlan], let url = URL(string: link) {
            await UIApplication.shared.open(url)
        }
    }
}

struct PlanCard: View {
    let name: String
    let price: String
    let period: String
    let color: Color
    let features: [String]
    let isSelected: Bool
    let isCurrent: Bool
    var badge: String? = nil
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(name).font(.headline).foregroundStyle(.primary)
                            if let badge = badge {
                                Text(badge)
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(color)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(color.opacity(0.15))
                                    .clipShape(Capsule())
                            }
                            if isCurrent {
                                Text("CURRENT")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.surface)
                                    .clipShape(Capsule())
                            }
                        }
                        HStack(alignment: .lastTextBaseline, spacing: 2) {
                            Text(price).font(.title2.bold()).foregroundStyle(color)
                            Text("/\(period)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(color)
                            .font(.title3)
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(features, id: \.self) { feature in
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark")
                                .font(.caption.bold())
                                .foregroundStyle(color)
                            Text(feature)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(14)
            .background(Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? color : Color.border, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}
