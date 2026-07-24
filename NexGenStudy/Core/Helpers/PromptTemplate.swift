import Foundation

/// Renders a subtool's prompt template against entered field values, matching
/// the web app's `promptFn` string assembly: `{field}` substitution plus
/// `[[ … ]]` optional segments dropped when a referenced field is empty.
enum PromptTemplate {
    static func render(_ template: String, with values: [String: String]) -> String {
        let trimmed = values.mapValues { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        var result = ""
        var index = template.startIndex

        while index < template.endIndex {
            if template[index] == "[", template.index(after: index) < template.endIndex,
               template[template.index(after: index)] == "[",
               let close = template.range(of: "]]", range: index..<template.endIndex) {
                let inner = String(template[template.index(index, offsetBy: 2)..<close.lowerBound])
                result += renderOptional(inner, with: trimmed)
                index = close.upperBound
            } else if template[index] == "{",
                      let close = template.range(of: "}", range: index..<template.endIndex) {
                let key = String(template[template.index(after: index)..<close.lowerBound])
                result += trimmed[key] ?? ""
                index = close.upperBound
            } else {
                result.append(template[index])
                index = template.index(after: index)
            }
        }
        return result
    }

    /// An optional segment renders only if every field it references is non-empty.
    private static func renderOptional(_ inner: String, with values: [String: String]) -> String {
        var referenced: [String] = []
        var out = ""
        var index = inner.startIndex
        while index < inner.endIndex {
            if inner[index] == "{", let close = inner.range(of: "}", range: index..<inner.endIndex) {
                let key = String(inner[inner.index(after: index)..<close.lowerBound])
                referenced.append(key)
                out += values[key] ?? ""
                index = close.upperBound
            } else {
                out.append(inner[index])
                index = inner.index(after: index)
            }
        }
        let allPresent = referenced.allSatisfy { !(values[$0] ?? "").isEmpty }
        return allPresent ? out : ""
    }
}
