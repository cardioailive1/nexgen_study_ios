import SwiftUI

struct ToolView: View {
    let tool: Tool
    @State private var selectedSubTool: SubTool
    @State private var output: String = ""
    @State private var xai: String = ""
    @State private var isGenerating = false
    @State private var errorMessage: String? = nil
    @State private var showSaved = false
    @State private var flashcards: [Flashcard] = []
    @State private var isFlashcardMode = false
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authManager: AuthManager

    init(tool: Tool) {
        self.tool = tool
        _selectedSubTool = State(initialValue: tool.subTools[0])
    }

    var body: some View {
        VStack(spacing: 0) {
            // Sub-tool picker
            if tool.subTools.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(tool.subTools) { sub in
                            SubToolChip(sub: sub, isSelected: selectedSubTool.id == sub.id)
                                .onTapGesture {
                                    selectedSubTool = sub
                                    output = ""
                                    xai = ""
                                    flashcards = []
                                }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }
                .background(Color.surface)
                Divider()
            }

            ScrollView {
                VStack(spacing: 16) {
                    // Input form
                    ToolFormView(tool: tool, subTool: selectedSubTool) { prompt, system in
                        await generate(prompt: prompt, system: system)
                    }
                    .disabled(isGenerating)

                    // Loading
                    if isGenerating {
                        GeneratingView()
                    }

                    // Error
                    if let error = errorMessage {
                        ErrorBanner(message: error)
                    }

                    // Flashcard output
                    if isFlashcardMode && !flashcards.isEmpty {
                        FlashcardOutputView(cards: $flashcards)
                    }

                    // Text output
                    if !output.isEmpty && !isFlashcardMode {
                        OutputView(
                            content: output,
                            xai: xai,
                            tool: tool.rawValue,
                            subTool: selectedSubTool.label
                        ) {
                            saveOutput()
                        }
                    }
                }
                .padding()
            }
        }
        .background(Color.background)
        .navigationTitle(selectedSubTool.label)
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if showSaved {
                SavedToast()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    func generate(prompt: String, system: String) async {
        guard !isGenerating else { return }
        errorMessage = nil
        isGenerating = true
        output = ""
        xai = ""
        flashcards = []
        isFlashcardMode = false

        do {
            let response = try await APIService.shared.generate(
                tool: tool.rawValue.lowercased().replacingOccurrences(of: " ", with: ""),
                subTool: selectedSubTool.id,
                prompt: prompt,
                system: system
            )

            if let error = response.error {
                errorMessage = error
                isGenerating = false
                return
            }

            let text = response.text ?? ""

            // Handle flashcard JSON
            if tool == .flash {
                isFlashcardMode = true
                if let data = text.data(using: .utf8),
                   let fc = try? JSONDecoder().decode(FlashcardResponse.self, from: data) {
                    flashcards = fc.cards
                } else {
                    // Try to extract JSON
                    if let start = text.range(of: "{"),
                       let data = text[start...].data(using: .utf8),
                       let fc = try? JSONDecoder().decode(FlashcardResponse.self, from: data) {
                        flashcards = fc.cards
                    } else {
                        errorMessage = "Could not parse flashcards. Please try again."
                    }
                }
            } else {
                // Extract XAI section
                let xaiMarker = "##XAI##"
                if let r1 = text.range(of: xaiMarker),
                   let r2 = text.range(of: xaiMarker, range: r1.upperBound..<text.endIndex) {
                    output = String(text[text.startIndex..<r1.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                    xai    = String(text[r1.upperBound..<r2.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                } else {
                    output = text
                }
            }

        } catch {
            errorMessage = error.localizedDescription
        }

        isGenerating = false
    }

    func saveOutput() {
        let saved = SavedOutput(
            tool: tool.rawValue,
            subTool: selectedSubTool.label,
            title: "\(selectedSubTool.label) — \(Date().formatted(date: .abbreviated, time: .omitted))",
            content: output
        )
        StorageService.shared.save(saved)
        withAnimation { showSaved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { showSaved = false }
        }
    }
}

struct SubToolChip: View {
    let sub: SubTool
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: sub.icon)
                .font(.caption)
            Text(sub.label)
                .font(.caption.bold())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(isSelected ? Color.accent : Color.surface)
        .foregroundStyle(isSelected ? Color.background : Color.primary)
        .clipShape(Capsule())
        .overlay(
            Capsule().stroke(isSelected ? Color.accent : Color.border, lineWidth: 1)
        )
    }
}

struct GeneratingView: View {
    @State private var dots = ""
    let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 12) {
            ProgressView()
                .tint(.accent)
            Text("NexGen Ultra is generating\(dots)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onReceive(timer) { _ in
            dots = dots.count < 3 ? dots + "." : ""
        }
    }
}

struct ErrorBanner: View {
    let message: String

    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.red)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct SavedToast: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            Text("Saved offline").font(.subheadline.bold())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .shadow(radius: 8)
        .frame(maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, 20)
    }
}
