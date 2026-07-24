import SwiftUI

/// Renders a subtool's input form from its catalog fields. Generation is wired
/// in P3 — the Generate button here is a placeholder that will call the real
/// AI service once it exists.
struct ToolFormView: View {
    let tool: Tool
    let subTool: SubTool

    @StateObject private var viewModel: ToolFormViewModel

    init(tool: Tool, subTool: SubTool) {
        self.tool = tool
        self.subTool = subTool
        _viewModel = StateObject(wrappedValue: ToolFormViewModel(subTool: subTool))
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

                PrimaryButton(title: "Generate",
                              isLoading: viewModel.isGenerating,
                              isEnabled: viewModel.canGenerate && !viewModel.promptTooLong) {
                    Task { await viewModel.generate(tool: tool.id) }
                }
            }
            .padding(Spacing.lg)
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .navigationTitle(subTool.label)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $viewModel.result) { result in
            OutputRouterView(result: result)
        }
        .sheet(isPresented: $viewModel.showUpgradeWall) {
            UpgradeWallView(message: "This tool needs a higher plan, or you've hit today's limit.")
        }
    }

    private func binding(for id: String) -> Binding<String> {
        Binding(
            get: { viewModel.values[id] ?? "" },
            set: { viewModel.values[id] = $0 }
        )
    }
}
