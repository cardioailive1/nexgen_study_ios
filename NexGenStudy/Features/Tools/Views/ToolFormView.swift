import SwiftUI

/// The input form for one sub-tool, with Generate pinned to the bottom.
struct ToolFormView: View {
    let tool: Tool
    let subTool: SubTool

    @StateObject private var viewModel: ToolFormViewModel

    init(tool: Tool, subTool: SubTool, prefill: String? = nil) {
        self.tool = tool
        self.subTool = subTool
        _viewModel = StateObject(wrappedValue: ToolFormViewModel(subTool: subTool, prefill: prefill))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                ForEach(subTool.fields) { field in
                    DynamicFieldView(field: field, value: binding(for: field.id))
                }

                if let error = viewModel.errorMessage {
                    InlineErrorBanner(message: error)
                }
                if viewModel.promptTooLong {
                    InlineErrorBanner(message: "That input is too long. Please shorten it.")
                }
                if tool.id == "clinical" {
                    Label("Nursing & Medicine answers aren't saved to History, to protect patient details.",
                          systemImage: "lock.shield")
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.muted)
                }
            }
            .padding(Spacing.lg)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(AppColor.background)
        .bottomActionBar {
            PrimaryButton(title: generateTitle,
                          isLoading: viewModel.isGenerating,
                          isEnabled: viewModel.canGenerate && !viewModel.promptTooLong) {
                Task { await viewModel.generate(tool: tool.id) }
            }
        }
        .navigationDestination(item: $viewModel.result) { result in
            OutputRouterView(result: result)
        }
        .sheet(isPresented: $viewModel.showUpgradeWall) {
            UpgradeWallView(message: "This tool needs a higher plan, or you've hit today's limit.")
        }
    }

    private var generateTitle: String {
        switch tool.id {
        case "essay": return "Generate essay"
        case "flash": return "Make flashcards"
        case "slides": return "Build slides"
        default: return "Generate"
        }
    }

    private func binding(for id: String) -> Binding<String> {
        Binding(
            get: { viewModel.values[id] ?? "" },
            set: { viewModel.values[id] = $0 }
        )
    }
}
