import Foundation

@MainActor
final class ToolFormViewModel: ObservableObject {
    let subTool: SubTool
    @Published var values: [String: String]
    @Published private(set) var isGenerating = false
    @Published private(set) var errorMessage: String?
    @Published var result: GenerationResult?
    @Published var showUpgradeWall = false

    private let service: AIServicing

    init(subTool: SubTool, service: AIServicing = AIAPIService()) {
        self.subTool = subTool
        self.service = service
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
        !isGenerating && subTool.fields.allSatisfy { field in
            field.optional || !(values[field.id] ?? "").trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    func builtPrompt() -> String {
        PromptTemplate.render(subTool.promptTemplate, with: values)
    }

    var promptTooLong: Bool {
        builtPrompt().count > AppConfig.maxPromptCharacters
    }

    func generate(tool: String) async {
        errorMessage = nil
        isGenerating = true
        defer { isGenerating = false }
        do {
            result = try await service.generate(
                tool: tool, subTool: subTool.id,
                prompt: builtPrompt(), system: subTool.system
            )
        } catch let net as NetworkError {
            switch net {
            case .upgradeRequired, .rateLimited:
                showUpgradeWall = true
            default:
                errorMessage = net.errorDescription ?? "Generation failed. Please try again."
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Generation failed. Please try again."
        }
    }
}
