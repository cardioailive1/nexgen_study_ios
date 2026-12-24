import Foundation

/// Picks the tool that best matches what the student typed into the Home
/// "What are you working on?" box. Checked in order; the first match wins.
enum AskRouter {
    private static let rules: [(tool: String, keywords: [String])] = [
        ("flash",    ["flashcard", "flash card", "quiz me", "revision card"]),
        ("slides",   ["slide", "presentation", "powerpoint", "pptx", "deck"]),
        ("cite",     ["citation", "cite", "reference", "bibliograph", "apa ", "mla ", "harvard style"]),
        ("clinical", ["nurs", "nclex", "osce", "patient", "clinical", "pharmac", "drug", "medication",
                      "care plan", "patho", "anatomy", "physiolog"]),
        ("lecture",  ["lecture", "transcript", "recording", "seminar"]),
        ("research", ["literature", "thesis", "argument", "counterargument", "research question"]),
        ("stem",     ["math", "equation", "calculus", "algebra", "physics", "chemistry", "biology", "proof",
                      "theorem", "code", "algorithm", "programming", "lab ", "explain"]),
        ("essay",    ["essay", "personal statement", "critical analysis", "compare", "contrast", "proposal"]),
        ("notes",    ["note", "summar", "concept map"])
    ]

    /// The tool id for `text`, defaulting to Study Notes.
    static func toolID(for text: String) -> String {
        let lower = " " + text.lowercased() + " "
        for rule in rules where rule.keywords.contains(where: { lower.contains($0) }) {
            return rule.tool
        }
        return "notes"
    }
}

/// Navigation target for a tool, optionally opening a given sub-tool with the
/// first text field already filled in.
struct ToolRoute: Hashable {
    let tool: Tool
    var subID: String? = nil
    var prefill: String? = nil
}
