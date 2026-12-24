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

    /// History is kept on the device. Nursing & Medicine prompts carry patient
    /// details, so their answers are never saved (the same rule as the web app).
    static let toolsNotSavedToHistory: Set<String> = ["clinical"]

    private let history: SavedOutputStore?

    /// - Parameter prefill: text typed on Home; goes into the first text field.
    init(subTool: SubTool,
         prefill: String? = nil,
         service: AIServicing = AIAPIService(),
         history: SavedOutputStore? = nil) {
        self.subTool = subTool
        self.service = service
        self.history = history
        var seed: [String: String] = [:]
        for field in subTool.fields {
            if field.type == .select, let first = field.options?.first {
                seed[field.id] = first
            } else {
                seed[field.id] = ""
            }
        }
        if let prefill, !prefill.isEmpty,
           let target = subTool.fields.first(where: { $0.type != .select }) {
            seed[target.id] = prefill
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
            let generated = try await service.generate(
                tool: tool, subTool: subTool.id,
                prompt: builtPrompt(), system: subTool.system
            )
            if !Self.toolsNotSavedToHistory.contains(tool) {
                (history ?? DIContainer.shared.savedStore).save(generated)
            }
            result = generated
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
