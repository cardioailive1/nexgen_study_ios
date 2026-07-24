import Foundation

@MainActor
final class ToolFormViewModel: ObservableObject {
    let subTool: SubTool
    @Published var values: [String: String]

    init(subTool: SubTool) {
        self.subTool = subTool
        var seed: [String: String] = [:]
        for field in subTool.fields {
            if field.type == .select, let first = field.options?.first {
                seed[field.id] = first
            } else {
                seed[field.id] = ""
            }
        }
        self.values = seed
    }

    var canGenerate: Bool {
        subTool.fields.allSatisfy { field in
            field.optional || !(values[field.id] ?? "").trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    func builtPrompt() -> String {
        PromptTemplate.render(subTool.promptTemplate, with: values)
    }

    var promptTooLong: Bool {
        builtPrompt().count > AppConfig.maxPromptCharacters
    }
}
