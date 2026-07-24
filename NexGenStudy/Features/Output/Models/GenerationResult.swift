import Foundation

/// A finished generation, split into the display body and the optional
/// explainable-AI block the system prompts emit around `##XAI##` markers.
struct GenerationResult: Equatable, Hashable {
    let tool: String
    let subTool: String
    let body: String
    let xai: String

    var hasXAI: Bool { !xai.isEmpty }

    static func from(rawText: String, tool: String, subTool: String) -> GenerationResult {
        let parts = rawText.components(separatedBy: "##XAI##")
        let body = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
        let xai = parts.count > 1
            ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            : ""
        return GenerationResult(tool: tool, subTool: subTool, body: body, xai: xai)
    }
}

extension GenerationResult: Identifiable {
    var id: String { "\(tool)/\(subTool)/\(body.hashValue)" }
}
