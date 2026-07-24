# NexGenStudy-IOS — P4: Flashcards, Exports and File Upload Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the `flash` tool's JSON into an interactive flip deck, let any output be exported to PDF / Word / (for slides) PowerPoint, and let students attach a PDF or text file whose text fills a form field.

**Architecture:** `FlashcardDeck.parse` decodes the `flash` JSON; `FlashcardDeckView` shows a swipeable, tappable deck. An `OutputRouterView` sends `flash` results to the deck and everything else to `OutputView`. `StudyExporter` builds PDF and Word-flavoured files from a title + markdown body; `StudyPptxExporter` builds a real `.pptx` from the `slides` JSON using a ported `ZipArchive`. `DocumentTextExtractor` pulls text from PDFs and plain-text files for the attach-file button.

**Tech Stack:** Swift 5, SwiftUI, iOS 17+, PDFKit, UIKit (`UIPrintPageRenderer`), `UIActivityViewController`, XCTest. No third-party dependencies.

## Global Constraints

- Deployment target 17.0, Swift 5.0, dev team `W9464NC4J7`, bundle id `com.W9464NC4J7.nexgenstudy`.
- No new dependencies. Foundation, SwiftUI, PDFKit, UIKit, XCTest only.
- Project root `/Users/rishinandan/Documents/NexGen/NexGenStudy-IOS`. Sources under `NexGenStudy/`, tests under `NexGenStudyTests/`. Filesystem-synchronised groups — **do not edit `project.pbxproj`.**
- Test/verify command:
  `xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`
- Every file opens with a one-line `///` responsibility comment.
- Reference exporters to port from: `~/Documents/NexGen/NexGen-IOS/NexGenChat/` — `Core/Helpers/ZipArchive.swift`, `Features/Chat/Services/ChatPDFExporter.swift`, `ChatDocExporter.swift`, `ChatPptxExporter.swift`, `Core/Extensions/ShareSheet.swift`.
- `flash` JSON shape: `{"cards":[{"q":"…","a":"…"}]}`. `slides` JSON shape: `{"title":"…","slides":[{"title":"…","bullets":["…"],"notes":"…"}]}`. Both may arrive wrapped in markdown code fences or with leading prose — parsers must tolerate that by extracting the outermost `{…}`.
- **DOCX file *reading* is out of scope** (iOS ships no unzip/inflate; the paste-into-textarea fallback covers it). File upload extracts PDF and plain-text/markdown/csv/json only. Marked with a `ponytail:` note.

---

### Task 1: Flashcard model and parser

**Files:**
- Create: `NexGenStudy/Features/Output/Models/Flashcard.swift`
- Test: `NexGenStudyTests/FlashcardParseTests.swift`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `struct Flashcard: Identifiable, Equatable { let id: UUID; let question: String; let answer: String }`
  - `enum FlashcardDeck { static func parse(_ raw: String) -> [Flashcard] }` — decodes `{"cards":[{"q","a"}]}`, tolerating code fences and leading text. Returns `[]` on failure.
  - `enum JSONExtractor { static func firstObject(in raw: String) -> String? }` — returns the substring from the first `{` to its matching `}`, so a JSON blob can be recovered from a fenced or prose-wrapped response. Shared with Task 5.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class FlashcardParseTests: XCTestCase {
    func testParsesCleanJSON() {
        let cards = FlashcardDeck.parse(#"{"cards":[{"q":"Q1","a":"A1"},{"q":"Q2","a":"A2"}]}"#)
        XCTAssertEqual(cards.count, 2)
        XCTAssertEqual(cards[0].question, "Q1")
        XCTAssertEqual(cards[1].answer, "A2")
    }

    func testParsesJSONWrappedInCodeFence() {
        let raw = "```json\n{\"cards\":[{\"q\":\"Q\",\"a\":\"A\"}]}\n```"
        XCTAssertEqual(FlashcardDeck.parse(raw).count, 1)
    }

    func testParsesJSONWithLeadingProse() {
        let raw = "Here are your flashcards:\n{\"cards\":[{\"q\":\"Q\",\"a\":\"A\"}]}"
        XCTAssertEqual(FlashcardDeck.parse(raw).first?.question, "Q")
    }

    func testMalformedYieldsEmpty() {
        XCTAssertTrue(FlashcardDeck.parse("not json at all").isEmpty)
        XCTAssertTrue(FlashcardDeck.parse(#"{"cards":"nope"}"#).isEmpty)
    }

    func testExtractorFindsBalancedObject() {
        XCTAssertEqual(JSONExtractor.firstObject(in: "x {\"a\":{\"b\":1}} y"), #"{"a":{"b":1}}"#)
        XCTAssertNil(JSONExtractor.firstObject(in: "no braces"))
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'FlashcardDeck' in scope`.

- [ ] **Step 3: Write `Flashcard.swift`**

```swift
import Foundation

/// One flashcard from the `flash` tool.
struct Flashcard: Identifiable, Equatable {
    let id = UUID()
    let question: String
    let answer: String
}

/// Parses the `flash` tool's JSON payload into cards.
enum FlashcardDeck {
    private struct Payload: Decodable {
        struct Card: Decodable { let q: String; let a: String }
        let cards: [Card]
    }

    static func parse(_ raw: String) -> [Flashcard] {
        guard let json = JSONExtractor.firstObject(in: raw),
              let data = json.data(using: .utf8),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            return []
        }
        return payload.cards.map { Flashcard(question: $0.q, answer: $0.a) }
    }
}

/// Recovers the first balanced `{ … }` object from a string that may be wrapped
/// in a code fence or preceded by prose.
enum JSONExtractor {
    static func firstObject(in raw: String) -> String? {
        guard let start = raw.firstIndex(of: "{") else { return nil }
        var depth = 0
        var index = start
        while index < raw.endIndex {
            let ch = raw[index]
            if ch == "{" { depth += 1 }
            else if ch == "}" {
                depth -= 1
                if depth == 0 { return String(raw[start...index]) }
            }
            index = raw.index(after: index)
        }
        return nil
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Output/Models/Flashcard.swift NexGenStudyTests/FlashcardParseTests.swift
git commit -m "feat: add flashcard model and tolerant JSON parser"
```

---

### Task 2: Flashcard deck view

**Files:**
- Create: `NexGenStudy/Features/Output/Views/FlashcardDeckView.swift`

**Interfaces:**
- Consumes: `Flashcard`, `FlashcardDeck`, design tokens.
- Produces: `FlashcardDeckView(rawJSON: String)` — parses on init; shows a swipeable, tappable 3D-flip deck with progress and prev/next controls. If parsing yields no cards, falls back to `MarkdownView(text: rawJSON)` so a malformed response is still readable.

Adapted from the team app's `FlashcardOutputView` (`~/Downloads/NexGenStudy/.../Views/Tools/FlashcardOutputView.swift`), re-pointed at our design tokens. No unit test — the parse logic (Task 1) is where the testable behaviour lives; the view is presentation.

- [ ] **Step 1: Write `FlashcardDeckView.swift`**

```swift
import SwiftUI

/// A swipeable, tappable flashcard deck built from the `flash` tool's JSON.
struct FlashcardDeckView: View {
    private let cards: [Flashcard]
    private let rawJSON: String

    @State private var index = 0
    @State private var flipped = false
    @State private var drag: CGSize = .zero

    init(rawJSON: String) {
        self.rawJSON = rawJSON
        self.cards = FlashcardDeck.parse(rawJSON)
    }

    var body: some View {
        Group {
            if cards.isEmpty {
                ScrollView { MarkdownView(text: rawJSON).padding(Spacing.lg) }
            } else {
                deck
            }
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Flashcards")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var deck: some View {
        VStack(spacing: Spacing.xl) {
            Text("\(index + 1) / \(cards.count)")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)

            ZStack {
                FlashcardFace(card: cards[index], flipped: $flipped)
                    .offset(drag)
                    .gesture(
                        DragGesture()
                            .onChanged { drag = $0.translation }
                            .onEnded(handleDragEnd)
                    )
            }
            .frame(height: 260)

            Text("Tap to reveal · swipe to move")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)

            HStack(spacing: Spacing.md) {
                navButton("chevron.left", enabled: index > 0) { step(-1) }
                navButton("chevron.right", enabled: index < cards.count - 1) { step(1) }
            }
        }
        .padding(Spacing.lg)
    }

    private func navButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.md)
                .background(AppColor.surface)
                .foregroundStyle(enabled ? AppColor.accent : AppColor.muted)
                .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        }
        .disabled(!enabled)
    }

    private func handleDragEnd(_ value: DragGesture.Value) {
        if value.translation.width < -80 { step(1) }
        else if value.translation.width > 80 { step(-1) }
        else { withAnimation(.spring()) { drag = .zero } }
    }

    private func step(_ delta: Int) {
        let next = index + delta
        guard next >= 0, next < cards.count else {
            withAnimation(.spring()) { drag = .zero }
            return
        }
        withAnimation(.spring()) {
            index = next
            flipped = false
            drag = .zero
        }
    }
}

/// A single card with a 3D flip between question and answer.
private struct FlashcardFace: View {
    let card: Flashcard
    @Binding var flipped: Bool

    var body: some View {
        ZStack {
            face(card.question, label: "QUESTION", color: AppColor.accent)
                .opacity(flipped ? 0 : 1)
                .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            face(card.answer, label: "ANSWER", color: AppColor.success)
                .opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(flipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
        }
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.4)) { flipped.toggle() }
        }
    }

    private func face(_ text: String, label: String, color: Color) -> some View {
        VStack(spacing: Spacing.md) {
            Text(label)
                .font(AppFont.caption())
                .foregroundStyle(color)
            Spacer()
            Text(text)
                .font(AppFont.headline())
                .multilineTextAlignment(.center)
                .foregroundStyle(AppColor.text)
            Spacer()
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(color.opacity(0.3), lineWidth: 1.5))
    }
}
```

- [ ] **Step 2: Verify the project builds**

Run the test command. Expected: all tests pass, view compiles.

- [ ] **Step 3: Commit**

```bash
git add NexGenStudy/Features/Output/Views/FlashcardDeckView.swift
git commit -m "feat: add flashcard deck view"
```

---

### Task 3: Route flash output to the deck

**Files:**
- Create: `NexGenStudy/Features/Output/Views/OutputRouterView.swift`
- Modify: `NexGenStudy/Features/Tools/Views/ToolFormView.swift`

**Interfaces:**
- Consumes: `GenerationResult`, `OutputView`, `FlashcardDeckView`.
- Produces: `OutputRouterView(result: GenerationResult)` — renders `FlashcardDeckView(rawJSON: result.body)` when `result.tool == "flash"`, otherwise `OutputView(result:)`. `ToolFormView`'s `navigationDestination(item:)` now pushes `OutputRouterView`.

- [ ] **Step 1: Write `OutputRouterView.swift`**

```swift
import SwiftUI

/// Chooses the right presentation for a finished generation: the flashcard deck
/// for the `flash` tool, the markdown output view for everything else.
struct OutputRouterView: View {
    let result: GenerationResult

    var body: some View {
        if result.tool == "flash" {
            FlashcardDeckView(rawJSON: result.body)
        } else {
            OutputView(result: result)
        }
    }
}
```

- [ ] **Step 2: Point the form's destination at the router**

In `ToolFormView.swift`, change:

```swift
        .navigationDestination(item: $viewModel.result) { result in
            OutputRouterView(result: result)
        }
```

- [ ] **Step 3: Verify the project builds**

Run the test command. Expected: all tests pass.

- [ ] **Step 4: Commit**

```bash
git add NexGenStudy/Features/Output/Views/OutputRouterView.swift NexGenStudy/Features/Tools/Views/ToolFormView.swift
git commit -m "feat: route flash output to the flashcard deck"
```

---

### Task 4: PDF and Word exporters

**Files:**
- Create: `NexGenStudy/Features/Output/Services/StudyExporter.swift`
- Create: `NexGenStudy/Core/Extensions/ShareSheet.swift` (port)
- Test: `NexGenStudyTests/StudyExporterTests.swift`

**Interfaces:**
- Consumes: `GenerationResult`, UIKit.
- Produces:
  - `enum StudyExporter { static func pdf(title:markdown:) -> URL?; static func word(title:markdown:) -> URL?; static func fileName(for title: String) -> String }`
  - `ShareSheet` and `ShareItem` (ported verbatim from the reference).

The exporters adapt `ChatPDFExporter` / `ChatDocExporter`: instead of a `Conversation`, they take a `title` and the markdown `body`, convert the markdown to simple HTML (headings, bullets, bold → tags), and render. Only `fileName(for:)` (filename sanitising) has branching worth testing.

- [ ] **Step 1: Port `ShareSheet.swift`**

```bash
cp ~/Documents/NexGen/NexGen-IOS/NexGenChat/Core/Extensions/ShareSheet.swift \
   NexGenStudy/Core/Extensions/ShareSheet.swift
```

- [ ] **Step 2: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class StudyExporterTests: XCTestCase {
    func testFileNameStripsIllegalCharacters() {
        XCTAssertEqual(StudyExporter.fileName(for: "A/B:C?D"), "A-B-C-D")
    }

    func testFileNameFallsBackWhenEmpty() {
        XCTAssertEqual(StudyExporter.fileName(for: "   "), "NexGen Study")
    }

    func testPDFProducesAReadableFile() throws {
        let url = try XCTUnwrap(StudyExporter.pdf(title: "Notes", markdown: "# Title\nBody"))
        XCTAssertEqual(url.pathExtension, "pdf")
        let data = try Data(contentsOf: url)
        XCTAssertGreaterThan(data.count, 500)          // a real PDF, not empty
        XCTAssertEqual(data.prefix(4), Data("%PDF".utf8))
    }

    func testWordProducesADocFile() throws {
        let url = try XCTUnwrap(StudyExporter.word(title: "Notes", markdown: "# Title\n- point"))
        XCTAssertEqual(url.pathExtension, "doc")
        let html = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(html.contains("schemas-microsoft-com:office:word"))
    }
}
```

- [ ] **Step 3: Run the test to verify it fails**

Expected: FAIL — `cannot find 'StudyExporter' in scope`.

- [ ] **Step 4: Write `StudyExporter.swift`**

Port the structure of `ChatPDFExporter` and `ChatDocExporter`, replacing the conversation-row builder with a markdown→HTML converter. Full implementation:

```swift
import UIKit

/// Exports a generated output (title + markdown body) to a PDF or a
/// Word-openable document, adapted from the NexGenChat exporters.
enum StudyExporter {

    static func pdf(title: String, markdown: String) -> URL? {
        let html = pdfHTML(title: title, body: htmlBody(markdown))
        let formatter = UIMarkupTextPrintFormatter(markupText: html)
        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(formatter, startingAtPageAt: 0)

        let page = CGRect(x: 0, y: 0, width: 612, height: 792)   // US Letter
        renderer.setValue(page, forKey: "paperRect")
        renderer.setValue(page.insetBy(dx: 28, dy: 36), forKey: "printableRect")

        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, page, nil)
        renderer.prepare(forDrawingPages: NSRange(location: 0, length: renderer.numberOfPages))
        let bounds = UIGraphicsGetPDFContextBounds()
        for i in 0..<renderer.numberOfPages {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: i, in: bounds)
        }
        UIGraphicsEndPDFContext()

        return write(data as Data, name: fileName(for: title), ext: "pdf")
    }

    static func word(title: String, markdown: String) -> URL? {
        let html = """
        <html xmlns:o="urn:schemas-microsoft-com:office:office" \
        xmlns:w="urn:schemas-microsoft-com:office:word" \
        xmlns="http://www.w3.org/TR/REC-html40">
        <head><meta charset="utf-8"><title>\(escape(title))</title></head>
        <body style="font:11pt/1.5 Calibri,Arial;color:#111">
          <h1 style="color:#0F2645">\(escape(title))</h1>
          \(htmlBody(markdown))
          <p style="font:9pt Arial;color:#888">Generated by NexGen Study · Corverxis Technologies</p>
        </body></html>
        """
        guard let data = html.data(using: .utf8) else { return nil }
        return write(data, name: fileName(for: title), ext: "doc")
    }

    // MARK: - Markdown → HTML (headings, bullets, bold)

    private static func htmlBody(_ markdown: String) -> String {
        var html = ""
        var inList = false
        for rawLine in markdown.components(separatedBy: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            let isBullet = line.hasPrefix("- ") || line.hasPrefix("* ")
            if inList, !isBullet { html += "</ul>"; inList = false }

            if line.hasPrefix("### ") {
                html += "<h3>\(inline(String(line.dropFirst(4))))</h3>"
            } else if line.hasPrefix("## ") {
                html += "<h2 style=\"color:#0077B6\">\(inline(String(line.dropFirst(3))))</h2>"
            } else if line.hasPrefix("# ") {
                html += "<h1 style=\"color:#0F2645\">\(inline(String(line.dropFirst(2))))</h1>"
            } else if isBullet {
                if !inList { html += "<ul>"; inList = true }
                html += "<li>\(inline(String(line.dropFirst(2))))</li>"
            } else if line.isEmpty {
                // paragraph break
            } else {
                html += "<p>\(inline(line))</p>"
            }
        }
        if inList { html += "</ul>" }
        return html
    }

    /// `**bold**` → `<b>bold</b>`, on already-escaped text.
    private static func inline(_ text: String) -> String {
        var out = escape(text)
        while let open = out.range(of: "**"),
              let close = out.range(of: "**", range: open.upperBound..<out.endIndex) {
            let inner = out[open.upperBound..<close.lowerBound]
            out.replaceSubrange(open.lowerBound..<close.upperBound, with: "<b>\(inner)</b>")
        }
        return out
    }

    private static func pdfHTML(title: String, body: String) -> String {
        """
        <html><body style="font:14px/1.55 -apple-system;color:#111;margin:0">
          <h1 style="color:#0F2645">\(escape(title))</h1>
          \(body)
          <div style="font:11px -apple-system;color:#888;margin-top:24px">Generated by NexGen Study · Corverxis Technologies</div>
        </body></html>
        """
    }

    // MARK: - Helpers

    static func fileName(for title: String) -> String {
        let base = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleaned = base.isEmpty ? "NexGen Study" : base
        return cleaned.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>"))
            .joined(separator: "-")
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private static func write(_ data: Data, name: String, ext: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).\(ext)")
        do { try data.write(to: url, options: .atomic); return url } catch { return nil }
    }
}
```

- [ ] **Step 5: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Features/Output/Services/StudyExporter.swift NexGenStudy/Core/Extensions/ShareSheet.swift NexGenStudyTests/StudyExporterTests.swift
git commit -m "feat: add PDF and Word exporters plus share sheet"
```

---

### Task 5: PowerPoint exporter

**Files:**
- Create: `NexGenStudy/Core/Helpers/ZipArchive.swift` (port)
- Create: `NexGenStudy/Features/Output/Services/StudyPptxExporter.swift`
- Test: `NexGenStudyTests/StudyPptxExporterTests.swift`

**Interfaces:**
- Consumes: `ZipArchive`, `JSONExtractor` (Task 1), Foundation.
- Produces:
  - `ZipArchive` and its private `CRC32` (ported verbatim).
  - `enum StudyPptxExporter { static func slides(from rawJSON: String) -> [PptxSlide]?; static func pptx(from rawJSON: String) -> URL? }`
  - `struct PptxSlide: Equatable { let title: String; let bullets: [String]; let notes: String }`

`slides(from:)` parses the `slides` JSON (title + slides array) into `PptxSlide`s; `pptx(from:)` builds a valid deck (cover slide from `title`, one slide per entry) with the ported OOXML machinery. Only the JSON parse is unit-tested; the OOXML string builders are ported unchanged.

- [ ] **Step 1: Port `ZipArchive.swift`**

```bash
cp ~/Documents/NexGen/NexGen-IOS/NexGenChat/Core/Helpers/ZipArchive.swift \
   NexGenStudy/Core/Helpers/ZipArchive.swift
```

No edits needed — it has no NexGenChat dependencies.

- [ ] **Step 2: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class StudyPptxExporterTests: XCTestCase {
    private let json = #"""
    {"title":"WW1","slides":[
      {"title":"Causes","bullets":["Alliances","Militarism"],"notes":"speaker"},
      {"title":"Effects","bullets":["Treaty"],"notes":""}
    ]}
    """#

    func testParsesSlides() {
        let slides = StudyPptxExporter.slides(from: json)
        XCTAssertEqual(slides?.count, 2)
        XCTAssertEqual(slides?[0].title, "Causes")
        XCTAssertEqual(slides?[0].bullets, ["Alliances", "Militarism"])
    }

    func testParsesSlidesWrappedInFence() {
        let fenced = "```json\n\(json)\n```"
        XCTAssertEqual(StudyPptxExporter.slides(from: fenced)?.count, 2)
    }

    func testMalformedYieldsNil() {
        XCTAssertNil(StudyPptxExporter.slides(from: "not json"))
    }

    func testPptxProducesAZipFile() throws {
        let url = try XCTUnwrap(StudyPptxExporter.pptx(from: json))
        XCTAssertEqual(url.pathExtension, "pptx")
        let data = try Data(contentsOf: url)
        XCTAssertEqual(data.prefix(2), Data([0x50, 0x4B]))     // "PK" zip signature
    }
}
```

- [ ] **Step 3: Run the test to verify it fails**

Expected: FAIL — `cannot find 'StudyPptxExporter' in scope`.

- [ ] **Step 4: Write `StudyPptxExporter.swift`**

Copy the OOXML part-builders (`contentTypes`, `rootRels`, `presentation`, `presentationRels`, `theme`, `slideMaster`, `slideMasterRels`, `slideLayout`, `slideLayoutRels`, `slideXML`, `slideRels`, `le`/date helpers) verbatim from `ChatPptxExporter.swift`. Replace only the `export` entry point and add the parser:

```swift
import Foundation

struct PptxSlide: Equatable {
    let title: String
    let bullets: [String]
    let notes: String
}

/// Builds a PowerPoint deck from the `slides` tool's JSON, using ZipArchive to
/// assemble the OOXML package. Part-builders are ported from NexGenChat.
enum StudyPptxExporter {

    private struct Payload: Decodable {
        struct Slide: Decodable {
            let title: String
            let bullets: [String]?
            let notes: String?
        }
        let title: String
        let slides: [Slide]
    }

    static func slides(from rawJSON: String) -> [PptxSlide]? {
        guard let json = JSONExtractor.firstObject(in: rawJSON),
              let data = json.data(using: .utf8),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            return nil
        }
        return payload.slides.map {
            PptxSlide(title: $0.title, bullets: $0.bullets ?? [], notes: $0.notes ?? "")
        }
    }

    static func pptx(from rawJSON: String) -> URL? {
        guard let json = JSONExtractor.firstObject(in: rawJSON),
              let data = json.data(using: .utf8),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            return nil
        }

        // Slide 1 is the cover; then one slide per entry.
        var deck: [(title: String, body: String)] = [(payload.title, "NexGen Study")]
        for slide in payload.slides {
            let body = (slide.bullets ?? []).map { "• \($0)" }.joined(separator: "\n")
            deck.append((slide.title, body))
        }

        var zip = ZipArchive()
        zip.addFile(path: "[Content_Types].xml", string: contentTypes(slideCount: deck.count))
        zip.addFile(path: "_rels/.rels", string: rootRels)
        zip.addFile(path: "ppt/presentation.xml", string: presentation(slideCount: deck.count))
        zip.addFile(path: "ppt/_rels/presentation.xml.rels", string: presentationRels(slideCount: deck.count))
        zip.addFile(path: "ppt/theme/theme1.xml", string: theme)
        zip.addFile(path: "ppt/slideMasters/slideMaster1.xml", string: slideMaster)
        zip.addFile(path: "ppt/slideMasters/_rels/slideMaster1.xml.rels", string: slideMasterRels)
        zip.addFile(path: "ppt/slideLayouts/slideLayout1.xml", string: slideLayout)
        zip.addFile(path: "ppt/slideLayouts/_rels/slideLayout1.xml.rels", string: slideLayoutRels)
        for (i, slide) in deck.enumerated() {
            let n = i + 1
            zip.addFile(path: "ppt/slides/slide\(n).xml", string: slideXML(title: slide.title, body: slide.body))
            zip.addFile(path: "ppt/slides/_rels/slide\(n).xml.rels", string: slideRels)
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(StudyExporter.fileName(for: payload.title)).pptx")
        do { try zip.data().write(to: url, options: .atomic); return url } catch { return nil }
    }

    // ↓↓↓ Port the following verbatim from NexGenChat's ChatPptxExporter.swift:
    //     contentTypes, rootRels, presentation, presentationRels, theme,
    //     slideMaster, slideMasterRels, slideLayout, slideLayoutRels,
    //     slideXML, slideRels, and any escape helper they use.
}
```

**Porting note:** open `~/Documents/NexGen/NexGen-IOS/NexGenChat/Features/Chat/Services/ChatPptxExporter.swift` and copy every `private static` part-builder below its `export` function into the marked region. They take `slideCount` / `title` / `body` and have no conversation dependency, so they drop in unchanged. Remove the `formattedDate`/`sanitizedFileName` helpers (we use `StudyExporter.fileName`).

- [ ] **Step 5: Run the tests to verify they pass**

Expected: all pass, including the `PK` zip-signature check.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Core/Helpers/ZipArchive.swift NexGenStudy/Features/Output/Services/StudyPptxExporter.swift NexGenStudyTests/StudyPptxExporterTests.swift
git commit -m "feat: add PowerPoint exporter for the slides tool"
```

---

### Task 6: Export menu in the output view

**Files:**
- Modify: `NexGenStudy/Features/Output/Views/OutputView.swift`

**Interfaces:**
- Consumes: `StudyExporter`, `StudyPptxExporter`, `ShareSheet`, `ShareItem`.
- Produces: `OutputView` gains a toolbar export menu — PDF and Word always; PowerPoint only when `result.tool == "slides"`. Tapping an option builds the file and presents a `ShareSheet`.

- [ ] **Step 1: Add export state and menu to `OutputView`**

Add state:

```swift
    @State private var shareItem: ShareItem?
```

Add a toolbar to the `ScrollView` (after `.navigationBarTitleDisplayMode(.inline)`):

```swift
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { export(.pdf) } label: { Label("Export PDF", systemImage: "doc.richtext") }
                    Button { export(.word) } label: { Label("Export Word", systemImage: "doc.text") }
                    if result.tool == "slides" {
                        Button { export(.pptx) } label: { Label("Export PowerPoint", systemImage: "rectangle.on.rectangle") }
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .tint(AppColor.accent)
            }
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
```

Add the helper and format enum inside `OutputView`:

```swift
    private enum ExportFormat { case pdf, word, pptx }

    private func export(_ format: ExportFormat) {
        let title = result.subTool
        let url: URL?
        switch format {
        case .pdf:  url = StudyExporter.pdf(title: title, markdown: fullText)
        case .word: url = StudyExporter.word(title: title, markdown: fullText)
        case .pptx: url = StudyPptxExporter.pptx(from: result.body)
        }
        if let url { shareItem = ShareItem(url: url) }
    }
```

- [ ] **Step 2: Verify the project builds**

Run the test command. Expected: all tests pass.

- [ ] **Step 3: Commit**

```bash
git add NexGenStudy/Features/Output/Views/OutputView.swift
git commit -m "feat: add export menu (PDF, Word, PowerPoint) to output"
```

---

### Task 7: Document text extractor

**Files:**
- Create: `NexGenStudy/Core/Helpers/DocumentTextExtractor.swift`
- Test: `NexGenStudyTests/DocumentTextExtractorTests.swift`

**Interfaces:**
- Consumes: PDFKit, Foundation.
- Produces: `enum DocumentTextExtractor { static func text(from url: URL) -> String? }` — PDF via PDFKit, and `.txt/.md/.csv/.json/.rtf` as UTF-8 text. Unsupported types (incl. `.docx`, `.doc`) return `nil`.

```
// ponytail: PDF + plain text only. DOCX/DOC reading needs an unzip+inflate that
// iOS ships no API for; the paste-into-textarea path already covers those.
// Upgrade: add a DEFLATE reader over the Compression framework if demand appears.
```

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
import PDFKit
@testable import NexGenStudy

final class DocumentTextExtractorTests: XCTestCase {

    private func tempFile(_ name: String, _ contents: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try contents.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    func testReadsPlainText() throws {
        let url = try tempFile("note.txt", "hello notes")
        XCTAssertEqual(DocumentTextExtractor.text(from: url), "hello notes")
    }

    func testReadsMarkdownAndCSVAndJSON() throws {
        XCTAssertEqual(DocumentTextExtractor.text(from: try tempFile("a.md", "# H")), "# H")
        XCTAssertEqual(DocumentTextExtractor.text(from: try tempFile("a.csv", "x,y")), "x,y")
        XCTAssertEqual(DocumentTextExtractor.text(from: try tempFile("a.json", "{}")), "{}")
    }

    func testReadsPDF() throws {
        // Build a one-page PDF containing known text.
        let page = CGRect(x: 0, y: 0, width: 300, height: 200)
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, page, nil)
        UIGraphicsBeginPDFPage()
        ("PDF body text" as NSString).draw(at: CGPoint(x: 20, y: 20),
            withAttributes: [.font: UIFont.systemFont(ofSize: 14)])
        UIGraphicsEndPDFContext()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("doc.pdf")
        try data.write(to: url)

        let text = DocumentTextExtractor.text(from: url)
        XCTAssertEqual(text?.contains("PDF body text"), true)
    }

    func testUnsupportedReturnsNil() throws {
        let url = try tempFile("thing.docx", "not really a docx")
        XCTAssertNil(DocumentTextExtractor.text(from: url))
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'DocumentTextExtractor' in scope`.

- [ ] **Step 3: Write `DocumentTextExtractor.swift`**

```swift
import Foundation
import PDFKit

/// Pulls plain text out of an imported file for a form field.
enum DocumentTextExtractor {
    // ponytail: PDF + plain text only. DOCX/DOC reading needs an unzip+inflate
    // that iOS ships no API for; the paste-into-textarea path already covers
    // those. Upgrade: a DEFLATE reader over the Compression framework.

    private static let plainExtensions: Set<String> = ["txt", "md", "markdown", "csv", "json", "rtf", "text"]

    static func text(from url: URL) -> String? {
        let ext = url.pathExtension.lowercased()
        if ext == "pdf" {
            guard let document = PDFDocument(url: url) else { return nil }
            let pages = (0..<document.pageCount).compactMap { document.page(at: $0)?.string }
            let joined = pages.joined(separator: "\n")
            return joined.isEmpty ? nil : joined
        }
        if plainExtensions.contains(ext) {
            return try? String(contentsOf: url, encoding: .utf8)
        }
        return nil
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Core/Helpers/DocumentTextExtractor.swift NexGenStudyTests/DocumentTextExtractorTests.swift
git commit -m "feat: add PDF and plain-text document extractor"
```

---

### Task 8: Attach-file button on textarea fields

**Files:**
- Modify: `NexGenStudy/Features/Tools/Views/DynamicFieldView.swift`

**Interfaces:**
- Consumes: `DocumentTextExtractor`, `UniformTypeIdentifiers`.
- Produces: textarea (and the P2 `upload`) fields gain an "Attach file" button that imports a document, extracts its text, and appends it to the field value. On an unsupported/empty file it shows a brief inline note.

- [ ] **Step 1: Add the importer to `DynamicFieldView`**

Add `import UniformTypeIdentifiers` at the top. Add state and, for `.textarea`/`.upload` fields, an attach button above the editor:

```swift
    @State private var importing = false
    @State private var importNote: String?
```

Replace the `upload`-note block and add an attach control for textarea/upload. Above `textArea` usage, render:

```swift
    private var attachButton: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Button {
                importing = true
            } label: {
                Label("Attach file", systemImage: "paperclip")
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.accent)
            }
            if let importNote {
                Text(importNote)
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
            }
        }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.pdf, .plainText, .commaSeparatedText, .json, .rtf, .text],
                      allowsMultipleSelection: false) { result in
            handleImport(result)
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        guard case let .success(urls) = result, let url = urls.first else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if let text = DocumentTextExtractor.text(from: url), !text.isEmpty {
            value = value.isEmpty ? text : value + "\n\n" + text
            importNote = "Added \(url.lastPathComponent)."
        } else {
            importNote = "Couldn't read that file. Paste the text instead."
        }
    }
```

Wire `attachButton` into the `.textarea, .upload` branch of `body` so it appears above the editor:

```swift
            case .textarea, .upload:
                attachButton
                textArea
```

Remove the old standalone `upload`-note `if` (the note now lives under the attach button).

- [ ] **Step 2: Verify the project builds**

Run the test command. Expected: all tests pass.

- [ ] **Step 3: Manual smoke check**

Build and run. Open a tool with a textarea (e.g. Study Notes → Notes from Text). Tap Attach file, pick a PDF or `.txt` from Files; its text fills the field. Generate a `flash` output and confirm the flip deck appears with working swipe/tap. Open a `slides` output's export menu and confirm PowerPoint is offered; other tools offer only PDF and Word.

- [ ] **Step 4: Commit**

```bash
git add NexGenStudy/Features/Tools/Views/DynamicFieldView.swift
git commit -m "feat: attach a PDF or text file to fill a form field"
```

---

### Task 9: Refresh the knowledge graph

- [ ] **Step 1: Rebuild**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
graphify update .
```

Expected: nodes include `FlashcardDeck`, `FlashcardDeckView`, `StudyExporter`, `StudyPptxExporter`, `ZipArchive`, `DocumentTextExtractor`. `graphify-out/` is gitignored; nothing to commit.

---

## Phase exit criteria

P4 is complete when:

1. `xcodebuild test` passes, including flashcard-parse, exporter, pptx-parse and extractor tests.
2. A `flash` generation shows an interactive flip deck; a malformed one falls back to readable text.
3. Any output exports to PDF and Word via the share sheet; `slides` also exports to a `.pptx` that opens in Keynote/PowerPoint.
4. A textarea field accepts an attached PDF or text file and fills with its extracted text.
5. DOCX reading is absent by design, with the paste fallback intact.

## What comes next

- **P4.5** — offline saved outputs, filling the Saved tab; a Save action joins `OutputView`.
- **P5** — StoreKit `SubscriptionManager` + `apple-verify` backend route + upgrade wall.
- **P6** — full Settings (MFA management, privacy, data export, delete account).
