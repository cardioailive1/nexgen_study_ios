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
                HStack(alignment: .firstTextBaseline) {
                    Text(product.displayName)
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(AppColor.text)
                    if isCurrent {
                        Text("Current plan")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(AppColor.onCyan)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(AppColor.cyan)
                            .clipShape(Capsule())
                    }
                    Spacer()
                    Text(product.displayPrice)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(AppColor.text)
                }
                Text(product.description)
                    .font(.system(size: 14))
                    .foregroundStyle(AppColor.dim)
                    .multilineTextAlignment(.leading)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isCurrent ? AppColor.accentSoft : AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                    .strokeBorder(isCurrent ? AppColor.cyan : AppColor.borderMid,
                                  lineWidth: isCurrent ? 2 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isCurrent)
    }
}
