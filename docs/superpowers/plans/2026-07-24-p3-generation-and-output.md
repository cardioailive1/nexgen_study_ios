# NexGenStudy-IOS — P3: Generation and Output Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Generate actually work: post the built prompt to `/api/ai/generate`, split the response into body + explainable-AI block, render it as formatted markdown with a collapsible XAI panel, show remaining daily usage, and host the whole app in a three-tab shell.

**Architecture:** `AIAPIService.generate` calls the Express API through the existing `APIClient` (bearer token, 401 refresh already handled). `GenerationResult` carries the split body/XAI. `OutputView` renders it with a line-based `MarkdownView`. `ToolFormViewModel` gains `generate()`, and `ToolFormView` pushes `OutputView` on success. `MainTabView` wraps Tools / Saved / Account tabs.

**Tech Stack:** Swift 5, SwiftUI, iOS 17+, XCTest. No new dependencies.

## Global Constraints

- Deployment target 17.0, Swift 5.0, dev team `W9464NC4J7`, bundle id `com.W9464NC4J7.nexgenstudy`.
- No new dependencies. Foundation, SwiftUI, XCTest only.
- Project root `/Users/rishinandan/Documents/NexGen/NexGenStudy-IOS`. Sources under `NexGenStudy/`, tests under `NexGenStudyTests/`. Filesystem-synchronised groups — **do not edit `project.pbxproj`.**
- Test/verify command:
  `xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`
- Every file opens with a one-line `///` responsibility comment.
- Generation request body is exactly `{ tool, subTool, prompt, system }`; response is `{ text, usage: { inputTokens, outputTokens, model } }` (`src/api/routes/ai.js`). Errors map through the existing `NetworkError` cases: `403`/`429` → upgrade/limit, `503` → retry.
- The XAI marker is the literal string `##XAI##`. `slides` and `flash` return raw JSON and carry no marker.
- Flashcard rendering (the `flash` tool's JSON) is **P4**, not here — in P3 a `flash` result shows its raw JSON text through the markdown view. Acceptable and noted.

---

### Task 1: Generation result and XAI splitter

**Files:**
- Create: `NexGenStudy/Features/Output/Models/GenerationResult.swift`
- Test: `NexGenStudyTests/GenerationResultTests.swift`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `struct GenerationResult: Equatable, Hashable { let tool: String; let subTool: String; let body: String; let xai: String; var hasXAI: Bool }`
  - `static func GenerationResult.from(rawText:tool:subTool:) -> GenerationResult` — splits on `##XAI##`.

Splitter rules:
- Split the raw text on `##XAI##`.
- 0 markers → whole text is `body`, `xai` empty.
- 1+ markers → `body` = text before the first marker (trimmed); `xai` = the text between the first and second marker, or after the first if there is no second (trimmed). Trailing empty segments ignored.
- `hasXAI` is true when `xai` is non-empty.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class GenerationResultTests: XCTestCase {
    func testNoMarkerKeepsWholeBody() {
        let r = GenerationResult.from(rawText: "# Notes\nBody text", tool: "notes", subTool: "from-text")
        XCTAssertEqual(r.body, "# Notes\nBody text")
        XCTAssertEqual(r.xai, "")
        XCTAssertFalse(r.hasXAI)
    }

    func testPairedMarkersExtractTheMiddle() {
        let raw = "Body here\n##XAI##\nHow I approached this\n##XAI##"
        let r = GenerationResult.from(rawText: raw, tool: "notes", subTool: "from-text")
        XCTAssertEqual(r.body, "Body here")
        XCTAssertEqual(r.xai, "How I approached this")
        XCTAssertTrue(r.hasXAI)
    }

    func testSingleTrailingMarkerTakesWhatFollows() {
        let raw = "Body here\n##XAI##\nMy reasoning follows"
        let r = GenerationResult.from(rawText: raw, tool: "essay", subTool: "academic")
        XCTAssertEqual(r.body, "Body here")
        XCTAssertEqual(r.xai, "My reasoning follows")
        XCTAssertTrue(r.hasXAI)
    }

    func testMarkerWithEmptyXAIYieldsNoXAI() {
        let raw = "Body here\n##XAI##\n   \n##XAI##"
        let r = GenerationResult.from(rawText: raw, tool: "notes", subTool: "mindmap")
        XCTAssertEqual(r.body, "Body here")
        XCTAssertFalse(r.hasXAI)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'GenerationResult' in scope`.

- [ ] **Step 3: Write `GenerationResult.swift`**

```swift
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
```

- [ ] **Step 4: Run the test to verify it passes**

Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Output/Models/GenerationResult.swift NexGenStudyTests/GenerationResultTests.swift
git commit -m "feat: add generation result with XAI splitter"
```

---

### Task 2: AI API service

**Files:**
- Create: `NexGenStudy/Networking/AIAPIService.swift`
- Test: `NexGenStudyTests/AIAPIServiceTests.swift`

**Interfaces:**
- Consumes: `APIClientProtocol`, `Endpoint`, `APIEndpoints.AI`, `GenerationResult`.
- Produces:
  - `struct GenerateRequest: Encodable { let tool, subTool, prompt, system: String }`
  - `struct GenerateResponse: Decodable { let text: String; let usage: Usage? }` with `struct Usage: Decodable, Equatable { let inputTokens, outputTokens: Int; let model: String }`
  - `struct UsageSnapshot: Decodable, Equatable { let today, total, limit, remaining: Int }`
  - `protocol AIServicing { func generate(tool:subTool:prompt:system:) async throws -> GenerationResult; func usage() async throws -> UsageSnapshot }`
  - `final class AIAPIService: AIServicing` with `init(client: APIClientProtocol = APIClient.shared)`.

`generate` posts the request, then folds the response text into `GenerationResult.from(...)` so callers get the split body/XAI directly.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

private final class MockAIClient: APIClientProtocol {
    var json: String = ""
    var error: Error?
    private(set) var lastEndpoint: Endpoint?

    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        lastEndpoint = endpoint
        if let error { throw error }
        return try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }
    func send(_ endpoint: Endpoint) async throws { lastEndpoint = endpoint; if let error { throw error } }
}

final class AIAPIServiceTests: XCTestCase {

    func testGenerateSplitsBodyAndXAI() async throws {
        let client = MockAIClient()
        client.json = #"{"text":"Body\n##XAI##\nReasoning","usage":{"inputTokens":10,"outputTokens":20,"model":"m"}}"#
        let service = AIAPIService(client: client)
        let result = try await service.generate(tool: "notes", subTool: "from-text",
                                                prompt: "P", system: "S")
        XCTAssertEqual(result.body, "Body")
        XCTAssertEqual(result.xai, "Reasoning")
        XCTAssertEqual(result.tool, "notes")
    }

    func testGeneratePostsTheExpectedBody() async throws {
        let client = MockAIClient()
        client.json = #"{"text":"x"}"#
        let service = AIAPIService(client: client)
        _ = try await service.generate(tool: "essay", subTool: "academic", prompt: "P", system: "S")

        let body = try XCTUnwrap(client.lastEndpoint?.body)
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(sent["tool"] as? String, "essay")
        XCTAssertEqual(sent["subTool"] as? String, "academic")
        XCTAssertEqual(sent["prompt"] as? String, "P")
        XCTAssertEqual(sent["system"] as? String, "S")
        XCTAssertEqual(client.lastEndpoint?.path, APIEndpoints.AI.generate)
    }

    func testGeneratePropagatesUpgradeRequired() async {
        let client = MockAIClient()
        client.error = NetworkError.upgradeRequired("Upgrade to continue.")
        let service = AIAPIService(client: client)
        do {
            _ = try await service.generate(tool: "notebook", subTool: "research", prompt: "P", system: "S")
            XCTFail("expected upgradeRequired")
        } catch {
            XCTAssertEqual(error as? NetworkError, .upgradeRequired("Upgrade to continue."))
        }
    }

    func testUsageDecodes() async throws {
        let client = MockAIClient()
        client.json = #"{"today":2,"total":11,"limit":3,"remaining":1}"#
        let service = AIAPIService(client: client)
        let usage = try await service.usage()
        XCTAssertEqual(usage, UsageSnapshot(today: 2, total: 11, limit: 3, remaining: 1))
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'AIAPIService' in scope`.

- [ ] **Step 3: Write `AIAPIService.swift`**

```swift
import Foundation

struct GenerateRequest: Encodable {
    let tool: String
    let subTool: String
    let prompt: String
    let system: String
}

struct GenerateResponse: Decodable {
    struct Usage: Decodable, Equatable {
        let inputTokens: Int
        let outputTokens: Int
        let model: String
    }
    let text: String
    let usage: Usage?
}

struct UsageSnapshot: Decodable, Equatable {
    let today: Int
    let total: Int
    let limit: Int
    let remaining: Int
}

/// Calls against the `/api/ai` router.
protocol AIServicing {
    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult
    func usage() async throws -> UsageSnapshot
}

final class AIAPIService: AIServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult {
        let endpoint = try Endpoint.json(
            APIEndpoints.AI.generate, .post,
            body: GenerateRequest(tool: tool, subTool: subTool, prompt: prompt, system: system)
        )
        let response = try await client.send(endpoint, as: GenerateResponse.self)
        return GenerationResult.from(rawText: response.text, tool: tool, subTool: subTool)
    }

    func usage() async throws -> UsageSnapshot {
        try await client.send(Endpoint(path: APIEndpoints.AI.usage), as: UsageSnapshot.self)
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Networking/AIAPIService.swift NexGenStudyTests/AIAPIServiceTests.swift
git commit -m "feat: add AI generation and usage API service"
```

---

### Task 3: Markdown renderer

**Files:**
- Create: `NexGenStudy/Features/Output/Views/MarkdownView.swift`
- Test: `NexGenStudyTests/MarkdownInlineTests.swift`

**Interfaces:**
- Consumes: design tokens.
- Produces:
  - `MarkdownView(text: String)` — renders line-by-line: `#`/`##`/`###` headings, `-`/`*` bullets, `**bold**` lines, blank spacers, and inline `**bold**` within paragraphs.
  - `enum MarkdownInline { static func attributed(_ line: String) -> AttributedString }` — converts inline `**bold**` runs to bold; the only piece with logic worth testing.

Line-based rendering is deliberate: `AttributedString(markdown:)` is inline-only and collapses the headings, bullet blocks and hard line breaks these prompts produce, so block layout is done by hand.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
import SwiftUI
@testable import NexGenStudy

final class MarkdownInlineTests: XCTestCase {
    func testPlainTextIsUnchanged() {
        let a = MarkdownInline.attributed("just text")
        XCTAssertEqual(String(a.characters), "just text")
    }

    func testBoldMarkersAreStripped() {
        let a = MarkdownInline.attributed("a **bold** word")
        XCTAssertEqual(String(a.characters), "a bold word")
    }

    func testTwoBoldRuns() {
        let a = MarkdownInline.attributed("**one** and **two**")
        XCTAssertEqual(String(a.characters), "one and two")
    }

    func testUnbalancedMarkerLeftAsIs() {
        let a = MarkdownInline.attributed("a **dangling")
        XCTAssertEqual(String(a.characters), "a **dangling")
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'MarkdownInline' in scope`.

- [ ] **Step 3: Write `MarkdownView.swift`**

```swift
import SwiftUI

/// Renders a subset of markdown the tool prompts emit: headings, bullets and
/// inline bold. Block layout is done per line because AttributedString(markdown:)
/// is inline-only and collapses these constructs.
struct MarkdownView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                lineView(line)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func lineView(_ line: String) -> some View {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("### ") {
            Text(String(trimmed.dropFirst(4)))
                .font(AppFont.headline())
                .foregroundStyle(AppColor.text)
                .padding(.top, Spacing.xs)
        } else if trimmed.hasPrefix("## ") {
            Text(String(trimmed.dropFirst(3)))
                .font(AppFont.title())
                .foregroundStyle(AppColor.accent)
                .padding(.top, Spacing.sm)
        } else if trimmed.hasPrefix("# ") {
            Text(String(trimmed.dropFirst(2)))
                .font(AppFont.largeTitle())
                .foregroundStyle(AppColor.text)
                .padding(.top, Spacing.sm)
        } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
            HStack(alignment: .top, spacing: Spacing.sm) {
                Circle()
                    .fill(AppColor.accent)
                    .frame(width: 5, height: 5)
                    .padding(.top, 7)
                Text(MarkdownInline.attributed(String(trimmed.dropFirst(2))))
                    .font(AppFont.body())
                    .foregroundStyle(AppColor.dim)
            }
        } else if trimmed.isEmpty {
            Spacer().frame(height: 2)
        } else {
            Text(MarkdownInline.attributed(trimmed))
                .font(AppFont.body())
                .foregroundStyle(AppColor.dim)
        }
    }
}

/// Converts inline `**bold**` runs in one line to an AttributedString.
enum MarkdownInline {
    static func attributed(_ line: String) -> AttributedString {
        var result = AttributedString()
        var rest = Substring(line)

        while let open = rest.range(of: "**") {
            guard let close = rest.range(of: "**", range: open.upperBound..<rest.endIndex) else {
                break
            }
            result += AttributedString(rest[rest.startIndex..<open.lowerBound])
            var bold = AttributedString(rest[open.upperBound..<close.lowerBound])
            bold.font = AppFont.body().bold()
            bold.foregroundColor = AppColor.text
            result += bold
            rest = rest[close.upperBound...]
        }
        result += AttributedString(rest)
        return result
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Output/Views/MarkdownView.swift NexGenStudyTests/MarkdownInlineTests.swift
git commit -m "feat: add line-based markdown renderer"
```

---

### Task 4: Output view

**Files:**
- Create: `NexGenStudy/Features/Output/Views/OutputView.swift`

**Interfaces:**
- Consumes: `GenerationResult`, `MarkdownView`, `ShareSheet` (already ported? if not, use `UIPasteboard` only), design tokens.
- Produces: `OutputView(result: GenerationResult)` — header with a Copy button, the markdown body, and a collapsed XAI disclosure when `result.hasXAI`.

No unit test — pure presentation. Copy uses `UIPasteboard`; the Save action and export menu arrive in P4/P4.5, so P3 leaves a single Copy control.

- [ ] **Step 1: Write `OutputView.swift`**

```swift
import SwiftUI

/// Displays a finished generation: markdown body plus a collapsible XAI panel.
struct OutputView: View {
    let result: GenerationResult

    @State private var showXAI = false
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                header
                MarkdownView(text: result.body)
                if result.hasXAI { xaiPanel }
            }
            .padding(Spacing.lg)
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Output")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        HStack {
            Label("Generated", systemImage: "sparkles")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.accent)
            Spacer()
            Button {
                UIPasteboard.general.string = fullText
                withAnimation { copied = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    withAnimation { copied = false }
                }
            } label: {
                Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(AppFont.caption())
                    .foregroundStyle(copied ? AppColor.success : AppColor.text)
            }
        }
    }

    private var xaiPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Button {
                withAnimation(.easeInOut) { showXAI.toggle() }
            } label: {
                HStack {
                    Image(systemName: "brain.head.profile")
                    Text("How I approached this")
                        .font(AppFont.callout())
                    Spacer()
                    Image(systemName: showXAI ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
                .foregroundStyle(AppColor.violet)
            }
            if showXAI {
                MarkdownView(text: result.xai)
            }
        }
        .padding(Spacing.lg)
        .background(AppColor.violet.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .stroke(AppColor.violet.opacity(0.2), lineWidth: 1)
        )
    }

    private var fullText: String {
        result.hasXAI ? "\(result.body)\n\n---\n\(result.xai)" : result.body
    }
}
```

- [ ] **Step 2: Verify the project builds**

Run the test command. Expected: all tests pass, `OutputView` compiles.

- [ ] **Step 3: Commit**

```bash
git add NexGenStudy/Features/Output/Views/OutputView.swift
git commit -m "feat: add output view with collapsible XAI panel"
```

---

### Task 5: Wire Generate to output

**Files:**
- Modify: `NexGenStudy/Features/Tools/ViewModels/ToolFormViewModel.swift`
- Modify: `NexGenStudy/Features/Tools/Views/ToolFormView.swift`
- Modify: `NexGenStudy/Features/Tools/Views/ToolGridView.swift`
- Test: `NexGenStudyTests/ToolFormGenerationTests.swift`

**Interfaces:**
- Consumes: `AIServicing`, `GenerationResult`.
- Produces:
  - `ToolFormViewModel` gains `init(subTool:service:)` (default `AIAPIService()`), `@Published private(set) var isGenerating: Bool`, `@Published private(set) var errorMessage: String?`, `@Published var result: GenerationResult?`, and `func generate(tool:) async`.
  - `ToolFormView` shows a spinner while generating, an inline error on failure, and pushes `OutputView` via `.navigationDestination(item:)` bound to `viewModel.result`.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

private final class StubAIService: AIServicing {
    var result: GenerationResult?
    var error: Error?
    private(set) var calls: [(tool: String, subTool: String, prompt: String, system: String)] = []

    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult {
        calls.append((tool, subTool, prompt, system))
        if let error { throw error }
        return result ?? GenerationResult(tool: tool, subTool: subTool, body: "B", xai: "")
    }
    func usage() async throws -> UsageSnapshot { UsageSnapshot(today: 0, total: 0, limit: 3, remaining: 3) }
}

@MainActor
final class ToolFormGenerationTests: XCTestCase {

    private func subTool() -> SubTool {
        let json = #"""
        {"id":"from-text","label":"Notes","icon":"x","system":"SYS","promptTemplate":"Topic: {topic}",
         "fields":[{"id":"topic","label":"Topic","type":"text"}]}
        """#
        return try! JSONDecoder().decode(SubTool.self, from: Data(json.utf8))
    }

    func testGenerateSendsBuiltPromptAndSystemThenPublishesResult() async {
        let service = StubAIService()
        service.result = GenerationResult(tool: "notes", subTool: "from-text", body: "Body", xai: "X")
        let vm = ToolFormViewModel(subTool: subTool(), service: service)
        vm.values["topic"] = "WW2"

        await vm.generate(tool: "notes")

        XCTAssertEqual(service.calls.count, 1)
        XCTAssertEqual(service.calls[0].prompt, "Topic: WW2")
        XCTAssertEqual(service.calls[0].system, "SYS")
        XCTAssertEqual(vm.result?.body, "Body")
        XCTAssertFalse(vm.isGenerating)
        XCTAssertNil(vm.errorMessage)
    }

    func testGenerateSurfacesServerError() async {
        let service = StubAIService()
        service.error = NetworkError.rateLimited("Daily generation limit reached.")
        let vm = ToolFormViewModel(subTool: subTool(), service: service)
        vm.values["topic"] = "WW2"

        await vm.generate(tool: "notes")

        XCTAssertNil(vm.result)
        XCTAssertEqual(vm.errorMessage, "Daily generation limit reached.")
        XCTAssertFalse(vm.isGenerating)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `extra argument 'service' in call` (the new initializer does not exist).

- [ ] **Step 3: Extend `ToolFormViewModel`**

Replace the class body's stored properties and init, and add `generate`:

```swift
@MainActor
final class ToolFormViewModel: ObservableObject {
    let subTool: SubTool
    @Published var values: [String: String]
    @Published private(set) var isGenerating = false
    @Published private(set) var errorMessage: String?
    @Published var result: GenerationResult?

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
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Generation failed. Please try again."
        }
    }
}
```

(The `canGenerate` change — `!isGenerating &&` — supersedes the P2 version; keep the existing `ToolFormViewModelTests` passing, which they do because `isGenerating` defaults to false.)

- [ ] **Step 4: Wire the view**

In `ToolFormView.swift`, replace the Generate button block and add the navigation destination:

```swift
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
```

And attach to the `ScrollView`:

```swift
        .navigationDestination(item: $viewModel.result) { result in
            OutputView(result: result)
        }
```

`GenerationResult` is already `Hashable` (Task 1), which `navigationDestination(item:)` needs via `Identifiable`; add `Identifiable` conformance in `GenerationResult.swift`:

```swift
extension GenerationResult: Identifiable {
    var id: String { "\(tool)/\(subTool)/\(body.hashValue)" }
}
```

- [ ] **Step 5: Remove the now-duplicate destination in the grid**

`ToolGridView` already registers `.navigationDestination(for: SubToolRoute.self)`. The `OutputView` push is driven by `navigationDestination(item:)` inside `ToolFormView`, so no change is needed in `ToolGridView` — verify it still compiles. If SwiftUI warns about the form's `navigationDestination(item:)` needing to be inside the stack, it is (the form is pushed into the grid's `NavigationStack`), so it works.

- [ ] **Step 6: Run the tests to verify they pass**

Expected: all pass, including the existing `ToolFormViewModelTests`.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/Features/Tools NexGenStudy/Features/Output/Models/GenerationResult.swift NexGenStudyTests/ToolFormGenerationTests.swift
git commit -m "feat: wire Generate to the AI service and push output"
```

---

### Task 6: Usage pill

**Files:**
- Create: `NexGenStudy/Features/Tools/ViewModels/UsageViewModel.swift`
- Create: `NexGenStudy/Features/Tools/Views/UsagePill.swift`
- Modify: `NexGenStudy/Features/Tools/Views/ToolGridView.swift`
- Test: `NexGenStudyTests/UsageViewModelTests.swift`

**Interfaces:**
- Consumes: `AIServicing`, `UsageSnapshot`.
- Produces:
  - `@MainActor final class UsageViewModel: ObservableObject { @Published private(set) var snapshot: UsageSnapshot?; init(service: AIServicing = AIAPIService()); func refresh() async }`
  - `UsagePill(snapshot: UsageSnapshot?)` — shows `remaining` of `limit` when the limit is a real cap, and nothing (or "Unlimited") when `limit` is the sentinel 999999 the server sends for paid plans.
  - `ToolGridView` shows the pill in its toolbar and refreshes on appear.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

private final class UsageStubService: AIServicing {
    var snapshot = UsageSnapshot(today: 1, total: 5, limit: 3, remaining: 2)
    var error: Error?
    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult {
        GenerationResult(tool: tool, subTool: subTool, body: "", xai: "")
    }
    func usage() async throws -> UsageSnapshot { if let error { throw error }; return snapshot }
}

@MainActor
final class UsageViewModelTests: XCTestCase {
    func testRefreshPublishesTheSnapshot() async {
        let service = UsageStubService()
        let vm = UsageViewModel(service: service)
        await vm.refresh()
        XCTAssertEqual(vm.snapshot?.remaining, 2)
    }

    func testRefreshLeavesSnapshotNilOnError() async {
        let service = UsageStubService()
        service.error = NetworkError.unauthorized
        let vm = UsageViewModel(service: service)
        await vm.refresh()
        XCTAssertNil(vm.snapshot)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'UsageViewModel' in scope`.

- [ ] **Step 3: Write `UsageViewModel.swift`**

```swift
import Foundation

@MainActor
final class UsageViewModel: ObservableObject {
    @Published private(set) var snapshot: UsageSnapshot?

    private let service: AIServicing

    init(service: AIServicing = AIAPIService()) {
        self.service = service
    }

    func refresh() async {
        snapshot = try? await service.usage()
    }
}
```

- [ ] **Step 4: Write `UsagePill.swift`**

The server sends `limit: 999999` for unlimited (paid) plans; treat anything ≥ 100000 as unlimited.

```swift
import SwiftUI

/// Compact daily-usage indicator for the Tools toolbar.
struct UsagePill: View {
    let snapshot: UsageSnapshot?

    var body: some View {
        if let snapshot {
            Text(label(for: snapshot))
                .font(AppFont.caption())
                .foregroundStyle(AppColor.accent)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.xs)
                .background(AppColor.accentSoft)
                .clipShape(Capsule())
        }
    }

    private func label(for snapshot: UsageSnapshot) -> String {
        snapshot.limit >= 100_000
            ? "Unlimited"
            : "\(snapshot.remaining)/\(snapshot.limit) today"
    }
}
```

- [ ] **Step 5: Add the pill to `ToolGridView`**

Add a `@StateObject private var usage = UsageViewModel()`, place `UsagePill(snapshot: usage.snapshot)` in a leading toolbar item, and `.task { await usage.refresh() }` on the `ScrollView`.

```swift
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    UsagePill(snapshot: usage.snapshot)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { Task { await authManager.signOut() } } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                    }
                    .tint(AppColor.accent)
                }
            }
            .task { await usage.refresh() }
```

- [ ] **Step 6: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/Features/Tools NexGenStudyTests/UsageViewModelTests.swift
git commit -m "feat: add daily usage pill to the tool grid"
```

---

### Task 7: Three-tab shell

**Files:**
- Create: `NexGenStudy/App/MainTabView.swift`
- Create: `NexGenStudy/Features/Saved/Views/SavedListView.swift` (placeholder until P4.5)
- Create: `NexGenStudy/Features/Settings/Views/AccountView.swift` (minimal until P6)
- Modify: `NexGenStudy/App/ContentView.swift`
- Modify: `NexGenStudy/Features/Tools/Views/ToolGridView.swift` (drop the temporary sign-out button — it moves to Account)

**Interfaces:**
- Consumes: `ToolGridView`, `AuthenticationManager`.
- Produces: `MainTabView()` with Tools / Saved / Account tabs; the authenticated route renders it.

Saved and Account are intentionally thin here — the real Saved store lands in P4.5 and full Settings in P6. Keeping the three-tab frame now means those phases fill a tab rather than restructure navigation.

- [ ] **Step 1: Write the placeholder `SavedListView.swift`**

```swift
import SwiftUI

/// Saved outputs tab. The local store and real list arrive in P4.5.
struct SavedListView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.md) {
                Image(systemName: "bookmark")
                    .font(.largeTitle)
                    .foregroundStyle(AppColor.muted)
                Text("Saved outputs will appear here.")
                    .font(AppFont.callout())
                    .foregroundStyle(AppColor.dim)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Saved")
        }
    }
}
```

- [ ] **Step 2: Write the minimal `AccountView.swift`**

```swift
import SwiftUI

/// Account tab. Full settings (MFA, privacy, delete account) arrive in P6.
struct AccountView: View {
    @EnvironmentObject private var authManager: AuthenticationManager

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(authManager.currentUser?.fullName ?? "—")
                            .font(AppFont.headline())
                            .foregroundStyle(AppColor.text)
                        Text(authManager.currentUser?.email ?? "")
                            .font(AppFont.caption())
                            .foregroundStyle(AppColor.muted)
                    }
                }
                Section("Subscription") {
                    HStack {
                        Text("Plan")
                        Spacer()
                        Text(authManager.currentUser?.plan.displayName ?? "—")
                            .foregroundStyle(AppColor.accent)
                    }
                }
                Section {
                    Button(role: .destructive) {
                        Task { await authManager.signOut() }
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Account")
        }
    }
}
```

- [ ] **Step 3: Write `MainTabView.swift`**

```swift
import SwiftUI

/// Signed-in shell: Tools, Saved and Account tabs.
struct MainTabView: View {
    var body: some View {
        TabView {
            ToolGridView()
                .tabItem { Label("Tools", systemImage: "square.grid.2x2.fill") }
            SavedListView()
                .tabItem { Label("Saved", systemImage: "bookmark.fill") }
            AccountView()
                .tabItem { Label("Account", systemImage: "person.circle.fill") }
        }
        .tint(AppColor.accent)
    }
}
```

- [ ] **Step 4: Point the router at `MainTabView`**

In `ContentView.swift`:

```swift
                case .authenticated:
                    MainTabView()
                        .transition(.opacity)
```

- [ ] **Step 5: Remove the temporary sign-out button from `ToolGridView`**

Delete the `.topBarTrailing` sign-out `ToolbarItem` added in P2/Task 6 — sign-out now lives in Account. Keep the `.topBarLeading` usage pill.

- [ ] **Step 6: Run the full suite**

Run the test command. Expected: all tests pass.

- [ ] **Step 7: Manual smoke check**

Build and run. Confirm: three tabs; Tools shows the grid with the usage pill; filling a form and tapping Generate reaches a live output screen (against the real API with a valid account) or a clean inline error if offline; the XAI panel expands; Account shows the plan and signs out.

- [ ] **Step 8: Commit**

```bash
git add NexGenStudy/App NexGenStudy/Features/Saved NexGenStudy/Features/Settings/Views/AccountView.swift NexGenStudy/Features/Tools/Views/ToolGridView.swift
git commit -m "feat: add three-tab shell with Tools, Saved and Account"
```

---

### Task 8: Refresh the knowledge graph

- [ ] **Step 1: Rebuild and confirm**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
graphify update .
```

Expected: nodes rise to include `AIAPIService`, `GenerationResult`, `OutputView`, `MarkdownView`, `MainTabView`, `UsageViewModel`. `graphify-out/` is gitignored; nothing to commit.

---

## Phase exit criteria

P3 is complete when:

1. `xcodebuild test` passes, including the generation, usage, splitter and markdown-inline tests.
2. Generate posts `{tool, subTool, prompt, system}` and pushes an output screen showing the body; the XAI panel expands when present.
3. The usage pill shows `remaining/limit` on Trial and "Unlimited" on paid plans.
4. The app runs in a three-tab shell; sign-out lives in Account.
5. `403`/`429`/`503` surface as clean inline errors, not crashes.

## What comes next

- **P4** — flashcard deck (replaces raw-JSON `flash` output), PDF/DOCX/PPTX export, file-upload extraction.
- **P4.5** — offline saved outputs, filling the Saved tab; a Save action joins OutputView.
- **P5** — StoreKit `SubscriptionManager` + `apple-verify` backend route + upgrade wall.
- **P6** — full Settings (MFA management, privacy, data export, delete account), replacing the minimal Account view.
