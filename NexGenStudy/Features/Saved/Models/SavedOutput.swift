import Foundation

/// A generation the user saved to the device.
struct SavedOutput: Codable, Identifiable, Hashable {
    let id: UUID
    let tool: String
    let subTool: String
    let title: String
    let content: String
    let createdAt: Date
}

extension SavedOutput {
    /// Builds a saved record from a finished generation. The title is the first
    /// markdown heading, or the subtool id plus a short date when there is none.
    /// `content` keeps the XAI block so reopening restores it.
    init(result: GenerationResult) {
        self.id = UUID()
        self.tool = result.tool
        self.subTool = result.subTool
        self.createdAt = Date()
        self.content = result.hasXAI
            ? "\(result.body)\n##XAI##\n\(result.xai)"
            : result.body
        self.title = SavedOutput.deriveTitle(body: result.body, subTool: result.subTool)
    }

    /// Reconstructs the generation for display, re-splitting the XAI block.
    var result: GenerationResult {
        GenerationResult.from(rawText: content, tool: tool, subTool: subTool)
    }

    private static func deriveTitle(body: String, subTool: String) -> String {
        for line in body.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("# ") { return String(trimmed.dropFirst(2)) }
            if trimmed.hasPrefix("## ") { return String(trimmed.dropFirst(3)) }
        }
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return "\(subTool) · \(formatter.string(from: Date()))"
    }
}
