import SwiftUI

/// Renders a subset of markdown the tool prompts emit: headings, bullets and
/// inline bold. Block layout is done per line because AttributedString(markdown:)
/// is inline-only and collapses these constructs.
struct MarkdownView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                lineView(line)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func lineView(_ line: String) -> some View {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("### ") {
            Text(String(trimmed.dropFirst(4)))
                .font(AppFont.headline())
                .foregroundStyle(AppColor.text)
                .padding(.top, Spacing.xs)
        } else if trimmed.hasPrefix("## ") {
            Text(String(trimmed.dropFirst(3)))
                .font(AppFont.title())
                .foregroundStyle(AppColor.accent)
                .padding(.top, Spacing.sm)
        } else if trimmed.hasPrefix("# ") {
            Text(String(trimmed.dropFirst(2)))
                .font(AppFont.largeTitle())
                .foregroundStyle(AppColor.text)
                .padding(.top, Spacing.sm)
        } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
            HStack(alignment: .top, spacing: Spacing.sm) {
                Circle()
                    .fill(AppColor.accent)
                    .frame(width: 5, height: 5)
                    .padding(.top, 7)
                Text(MarkdownInline.attributed(String(trimmed.dropFirst(2))))
                    .font(AppFont.body())
                    .foregroundStyle(AppColor.dim)
            }
        } else if trimmed.isEmpty {
            Spacer().frame(height: 2)
        } else {
            Text(MarkdownInline.attributed(trimmed))
                .font(AppFont.body())
                .foregroundStyle(AppColor.dim)
        }
    }
}

/// Converts inline `**bold**` runs in one line to an AttributedString.
enum MarkdownInline {
    static func attributed(_ line: String) -> AttributedString {
        var result = AttributedString()
        var rest = Substring(line)

        while let open = rest.range(of: "**") {
            guard let close = rest.range(of: "**", range: open.upperBound..<rest.endIndex) else {
                break
            }
            result += AttributedString(rest[rest.startIndex..<open.lowerBound])
            var bold = AttributedString(rest[open.upperBound..<close.lowerBound])
            bold.font = AppFont.body().bold()
            bold.foregroundColor = AppColor.text
            result += bold
            rest = rest[close.upperBound...]
        }
        result += AttributedString(rest)
        return result
    }
}
