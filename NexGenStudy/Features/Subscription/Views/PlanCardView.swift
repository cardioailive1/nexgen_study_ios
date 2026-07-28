import SwiftUI
import StoreKit

/// One subscription option in the upgrade wall.
struct PlanCardView: View {
    let product: Product
    let isCurrent: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                HStack {
                    Text(product.displayName)
                        .font(AppFont.headline())
                        .foregroundStyle(AppColor.text)
                    if isCurrent {
                        Label("SELECTED", systemImage: "checkmark.circle.fill")
                            .labelStyle(.titleAndIcon)
                            .font(AppFont.caption())
                            .foregroundStyle(AppColor.accent)
                    }
                    Spacer()
                    Text(product.displayPrice)
                        .font(AppFont.headline())
                        .foregroundStyle(AppColor.accent)
                }
                Text(product.description)
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.dim)
                    .multilineTextAlignment(.leading)
            }
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.lg)
                    .stroke(isCurrent ? AppColor.accent : AppColor.border,
                            lineWidth: isCurrent ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isCurrent)
    }
}
