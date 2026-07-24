# NexGenStudy-IOS — P2: Tool Catalog and Forms Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Render all 10 tools and their ~44 subtools from a bundled data catalog, drilling grid → subtool list → dynamically-built input form, with a prompt-template engine that reproduces the web app's prompt assembly. Generation itself is wired in P3.

**Architecture:** A committed `ToolCatalog.json` (hand-authored from the team app's `PromptEngine.swift` + `ToolFormView.swift`, plus the web `index.html` for `clinical`) decodes into `Codable` models. One generic `ToolFormView` renders any subtool from its `fields`. `PromptTemplate` turns a subtool's `promptTemplate` string plus the entered field values into the exact prompt the API expects. A validation test guards the catalog against drift.

**Tech Stack:** Swift 5, SwiftUI, iOS 17+, XCTest. No new dependencies.

## Global Constraints

- Deployment target 17.0, Swift 5.0, dev team `W9464NC4J7`, bundle id `com.W9464NC4J7.nexgenstudy`.
- No new dependencies. Foundation, SwiftUI, XCTest only.
- Project root: `/Users/rishinandan/Documents/NexGen/NexGenStudy-IOS`. App sources under `NexGenStudy/`, tests under `NexGenStudyTests/`.
- Filesystem-synchronised Xcode groups: new files on disk join the target automatically. `Resources/ToolCatalog.json` is picked up as a bundle resource the same way. **Do not edit `project.pbxproj`.**
- Test/verify command:
  `xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`
  (If that simulator is absent, `xcrun simctl list devices available` and substitute.)
- Every file opens with a one-line `///` responsibility comment.
- 10 tools, exact ids and order: `notes, essay, lecture, research, slides, flash, cite, notebook, stem, clinical`. Note `cite` (not `citations`) and `flash` — these are the ids the server's `validateAiRequest` validator accepts (`src/api/routes/ai.js`).
- Sources of truth for prompts and fields:
  - Team app `~/Downloads/NexGenStudy/NexGenStudy/Services/PromptEngine.swift` — system prompts (9 tools).
  - Team app `~/Downloads/NexGenStudy/NexGenStudy/Views/Tools/ToolFormView.swift` — fields, picker options, prompt assembly (9 tools).
  - Web `~/Documents/NexGen/Nexgen_study/src/frontend/public/index.html` — the `clinical` tool (10th, ~14 subtools), and the authoritative subtool id lists for every tool.
- `notebook` is Researcher-only (`requiredPlan: "RESEARCHER"`); every other tool is `nil`.

---

### Task 1: Catalog data models

**Files:**
- Create: `NexGenStudy/Features/Tools/Models/ToolCatalog.swift`
- Test: `NexGenStudyTests/ToolCatalogModelTests.swift`

**Interfaces:**
- Consumes: `Plan`.
- Produces:
  - `enum FieldType: String, Codable { case text, textarea, select, upload }`
  - `struct Field: Codable, Identifiable, Equatable { let id, label: String; let type: FieldType; let placeholder: String?; let options: [String]?; let rows: Int?; let optional: Bool }` with a decoder that defaults `optional` to `false` when the key is absent.
  - `struct SubTool: Codable, Identifiable, Equatable { let id, label, icon: String; let fields: [Field]; let system, promptTemplate: String }`
  - `struct Tool: Codable, Identifiable, Equatable { let id, title, subtitle, icon: String; let requiredPlan: Plan?; let subs: [SubTool] }`
  - `struct ToolCatalog: Codable, Equatable { let tools: [Tool] }`

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class ToolCatalogModelTests: XCTestCase {
    private func decode(_ json: String) throws -> ToolCatalog {
        try JSONDecoder().decode(ToolCatalog.self, from: Data(json.utf8))
    }

    func testDecodesAToolWithASubtoolAndFields() throws {
        let catalog = try decode(#"""
        {"tools":[{"id":"notes","title":"Study Notes","subtitle":"…","icon":"note.text",
          "requiredPlan":null,"subs":[
            {"id":"from-text","label":"Notes from Text","icon":"doc.text",
             "system":"S","promptTemplate":"Topic: {topic}",
             "fields":[{"id":"topic","label":"Topic","type":"text","placeholder":"e.g. X"}]}
          ]}]}
        """#)
        let tool = try XCTUnwrap(catalog.tools.first)
        XCTAssertEqual(tool.id, "notes")
        XCTAssertNil(tool.requiredPlan)
        let field = try XCTUnwrap(tool.subs.first?.fields.first)
        XCTAssertEqual(field.type, .text)
        XCTAssertFalse(field.optional)          // defaulted when absent
        XCTAssertNil(field.options)
    }

    func testDecodesResearcherGateAndOptionalFlagAndSelectOptions() throws {
        let catalog = try decode(#"""
        {"tools":[{"id":"notebook","title":"Notebook","subtitle":"…","icon":"testtube.2",
          "requiredPlan":"RESEARCHER","subs":[
            {"id":"research","label":"Critique","icon":"bubble.left","system":"S",
             "promptTemplate":"Focus: {focus}",
             "fields":[
               {"id":"level","label":"Level","type":"select","options":["A","B"]},
               {"id":"focus","label":"Focus","type":"text","optional":true}
             ]}
          ]}]}
        """#)
        let tool = try XCTUnwrap(catalog.tools.first)
        XCTAssertEqual(tool.requiredPlan, .researcher)
        XCTAssertEqual(tool.subs[0].fields[0].options, ["A", "B"])
        XCTAssertTrue(tool.subs[0].fields[1].optional)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run the test command. Expected: FAIL — `cannot find type 'ToolCatalog' in scope`.

- [ ] **Step 3: Write `ToolCatalog.swift`**

```swift
import Foundation

/// Data model for the bundled tool catalog. See Resources/ToolCatalog.json.
enum FieldType: String, Codable {
    case text, textarea, select, upload
}

struct Field: Codable, Identifiable, Equatable {
    let id: String
    let label: String
    let type: FieldType
    let placeholder: String?
    let options: [String]?
    let rows: Int?
    let optional: Bool

    private enum CodingKeys: String, CodingKey {
        case id, label, type, placeholder, options, rows, optional
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id          = try c.decode(String.self, forKey: .id)
        label       = try c.decode(String.self, forKey: .label)
        type        = try c.decode(FieldType.self, forKey: .type)
        placeholder = try c.decodeIfPresent(String.self, forKey: .placeholder)
        options     = try c.decodeIfPresent([String].self, forKey: .options)
        rows        = try c.decodeIfPresent(Int.self, forKey: .rows)
        optional    = try c.decodeIfPresent(Bool.self, forKey: .optional) ?? false
    }
}

struct SubTool: Codable, Identifiable, Equatable {
    let id: String
    let label: String
    let icon: String
    let fields: [Field]
    let system: String
    let promptTemplate: String
}

struct Tool: Codable, Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let requiredPlan: Plan?
    let subs: [SubTool]
}

struct ToolCatalog: Codable, Equatable {
    let tools: [Tool]
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run the test command. Expected: all tests pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Tools/Models/ToolCatalog.swift NexGenStudyTests/ToolCatalogModelTests.swift
git commit -m "feat: add tool catalog data models"
```

---

### Task 2: Prompt template engine

**Files:**
- Create: `NexGenStudy/Core/Helpers/PromptTemplate.swift`
- Test: `NexGenStudyTests/PromptTemplateTests.swift`

**Interfaces:**
- Consumes: nothing.
- Produces: `enum PromptTemplate { static func render(_ template: String, with values: [String: String]) -> String }`

Semantics (must match the web `promptFn` behaviour, §4.3 of the spec):
- `{fieldId}` → the trimmed value for `fieldId`, or empty string if missing.
- `[[ … ]]` → the inner text with its `{…}` substituted, but the whole segment is dropped if **any** `{fieldId}` referenced inside it resolves to empty/whitespace. No nesting.
- Text outside braces is copied verbatim.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class PromptTemplateTests: XCTestCase {
    func testSubstitutesPlainPlaceholders() {
        let out = PromptTemplate.render("Topic: {topic}. Level: {level}.",
                                        with: ["topic": "WW2", "level": "PhD"])
        XCTAssertEqual(out, "Topic: WW2. Level: PhD.")
    }

    func testMissingFieldBecomesEmpty() {
        let out = PromptTemplate.render("Topic: {topic}.", with: [:])
        XCTAssertEqual(out, "Topic: .")
    }

    func testOptionalSegmentIncludedWhenFieldPresent() {
        let out = PromptTemplate.render("A{[[. Focus: {focus}]]}B".replacingOccurrences(of: "{[[", with: "[[").replacingOccurrences(of: "]]}", with: "]]"),
                                        with: ["focus": "causes"])
        XCTAssertEqual(out, "A. Focus: causesB")
    }

    func testOptionalSegmentDroppedWhenFieldEmpty() {
        let out = PromptTemplate.render("A[[. Focus: {focus}]]B", with: ["focus": ""])
        XCTAssertEqual(out, "AB")
    }

    func testOptionalSegmentDroppedWhenFieldWhitespace() {
        let out = PromptTemplate.render("A[[. Focus: {focus}]]B", with: ["focus": "   "])
        XCTAssertEqual(out, "AB")
    }

    func testOptionalSegmentDroppedWhenFieldMissing() {
        let out = PromptTemplate.render("A[[. Focus: {focus}]]B", with: [:])
        XCTAssertEqual(out, "AB")
    }

    func testValuesAreTrimmed() {
        let out = PromptTemplate.render("Topic: {topic}", with: ["topic": "  WW2  "])
        XCTAssertEqual(out, "Topic: WW2")
    }

    func testRealWorldTemplateMatchesWebPromptFn() {
        // Web: 'Study level: '+d.level+'. Topic: '+d.topic+(d.focus?'. Focus on: '+d.focus:'')+'. Document: """'+d.content+'"""'
        let template = #"Study level: {level}. Topic: {topic}[[. Focus on: {focus}]]. Document: """{content}""""#
        let withFocus = PromptTemplate.render(template,
            with: ["level": "PhD", "topic": "X", "focus": "Y", "content": "Z"])
        XCTAssertEqual(withFocus, #"Study level: PhD. Topic: X. Focus on: Y. Document: """Z""""#)
        let withoutFocus = PromptTemplate.render(template,
            with: ["level": "PhD", "topic": "X", "focus": "", "content": "Z"])
        XCTAssertEqual(withoutFocus, #"Study level: PhD. Topic: X. Document: """Z""""#)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'PromptTemplate' in scope`.

- [ ] **Step 3: Write `PromptTemplate.swift`**

```swift
import Foundation

/// Renders a subtool's prompt template against entered field values, matching
/// the web app's `promptFn` string assembly: `{field}` substitution plus
/// `[[ … ]]` optional segments dropped when a referenced field is empty.
enum PromptTemplate {
    static func render(_ template: String, with values: [String: String]) -> String {
        let trimmed = values.mapValues { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        var result = ""
        var index = template.startIndex

        while index < template.endIndex {
            if template[index] == "[", template.index(after: index) < template.endIndex,
               template[template.index(after: index)] == "[",
               let close = template.range(of: "]]", range: index..<template.endIndex) {
                let inner = String(template[template.index(index, offsetBy: 2)..<close.lowerBound])
                result += renderOptional(inner, with: trimmed)
                index = close.upperBound
            } else if template[index] == "{",
                      let close = template.range(of: "}", range: index..<template.endIndex) {
                let key = String(template[template.index(after: index)..<close.lowerBound])
                result += trimmed[key] ?? ""
                index = close.upperBound
            } else {
                result.append(template[index])
                index = template.index(after: index)
            }
        }
        return result
    }

    /// An optional segment renders only if every field it references is non-empty.
    private static func renderOptional(_ inner: String, with values: [String: String]) -> String {
        var referenced: [String] = []
        var out = ""
        var index = inner.startIndex
        while index < inner.endIndex {
            if inner[index] == "{", let close = inner.range(of: "}", range: index..<inner.endIndex) {
                let key = String(inner[inner.index(after: index)..<close.lowerBound])
                referenced.append(key)
                out += values[key] ?? ""
                index = close.upperBound
            } else {
                out.append(inner[index])
                index = inner.index(after: index)
            }
        }
        let allPresent = referenced.allSatisfy { !(values[$0] ?? "").isEmpty }
        return allPresent ? out : ""
    }
}
```

- [ ] **Step 4: Run the test to verify it passes**

Expected: all tests pass. If `testOptionalSegmentIncludedWhenFieldPresent` looks awkward, note its intent: it just builds the string `"A[[. Focus: {focus}]]B"` — simplify the test to that literal if the replacement dance is confusing:

```swift
    func testOptionalSegmentIncludedWhenFieldPresent() {
        let out = PromptTemplate.render("A[[. Focus: {focus}]]B", with: ["focus": "causes"])
        XCTAssertEqual(out, "A. Focus: causesB")
    }
```

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Core/Helpers/PromptTemplate.swift NexGenStudyTests/PromptTemplateTests.swift
git commit -m "feat: add prompt template engine matching the web promptFn"
```

---

### Task 3: Author the tool catalog JSON

**Files:**
- Create: `NexGenStudy/Resources/ToolCatalog.json`
- Test: `NexGenStudyTests/ToolCatalogIntegrityTests.swift`

**Interfaces:**
- Consumes: `ToolCatalog`, `PromptTemplate`.
- Produces: the bundled `ToolCatalog.json` resource, loadable via `Bundle.main.url(forResource: "ToolCatalog", withExtension: "json")`.

This is data entry, guarded by an integrity test. Author all 10 tools. For each subtool: copy the `system` string, translate the prompt-assembly to a `promptTemplate`, and list the `fields`.

**Translation rules (source → catalog):**
- Team `PromptEngine.systemPrompt(tool:subTool:)` case → the subtool's `system`, verbatim.
- Team `ToolFormView.buildPrompt()` case → the `promptTemplate`. A Swift `if !x.isEmpty { p += " …\(x)" }` or `\(x.isEmpty ? "" : " …\(x)")` becomes `[[ … {x}]]`. Straight interpolation `"Topic: \(topic)"` becomes `Topic: {topic}`.
- Team `ToolFormView` `Form*` calls → the `fields`, in the same order. `FormPicker(options:)` → `type:"select"` with those `options`. `FormTextArea` → `type:"textarea"` with `rows` (default 4). `FormTextField` → `type:"text"`. Fields whose label says "(optional)" or that the prompt only includes conditionally → `"optional": true`.
- `clinical` (10th tool) comes from `Nexgen_study/src/frontend/public/index.html`: subtool ids at lines 239-251, definitions in the `clinical: { … }` block of the `TOOLS` object. **Fix the two typos in the web source** when translating: the `homework` promptFn has `'Assignment: +d.task+.'` and the `casestudy` promptFn has `'Case: +d.case+'` — both are missing quotes; the correct templates are `Assignment: {task}.` and `Case: {case}` respectively.
- Icons are SF Symbol names. Reuse the team app's `Tool.icon` / `SubTool.icon` choices for the 9 tools; for `clinical` and its subtools pick sensible SF Symbols (e.g. tool `cross.case.fill`; concepts `allergens`, pharmacology `pills.fill`, anatomy `lungs.fill`, etc.). The integrity test does not check icon validity, only that the string is non-empty.

**Subtool inventory (must match exactly):**
- `notes`: from-text, from-upload, mindmap
- `essay`: academic, critique, compare, personal, proposal
- `lecture`: lecture
- `research`: lit, argue, counter, thesis
- `slides`: slides
- `flash`: flash
- `cite`: cite
- `notebook`: research, bizplan, docreview, recommend, debate
- `stem`: explain, problems, proofguide, labdesign, codelearn, formulasheet
- `clinical`: concepts, homework, pharmacology, casestudy, nursingprocess, anatomy, pathophysiology, mentalhealth, clinicalskills, leadership, evidencepractice, examprep, reflection

- [ ] **Step 1: Write the integrity test**

This is the drift-catcher. Author it first so the catalog is validated as it is written.

```swift
import XCTest
@testable import NexGenStudy

final class ToolCatalogIntegrityTests: XCTestCase {

    private func loadCatalog() throws -> ToolCatalog {
        let url = try XCTUnwrap(
            Bundle(for: Self.self).url(forResource: "ToolCatalog", withExtension: "json"),
            "ToolCatalog.json is not bundled")
        // The resource lands in the app bundle, not the test bundle; fall back.
        let data: Data
        if let d = try? Data(contentsOf: url) {
            data = d
        } else {
            let appURL = try XCTUnwrap(Bundle.main.url(forResource: "ToolCatalog", withExtension: "json"))
            data = try Data(contentsOf: appURL)
        }
        return try JSONDecoder().decode(ToolCatalog.self, from: data)
    }

    func testCatalogDecodes() throws {
        _ = try loadCatalog()
    }

    func testHasAllTenToolsInOrder() throws {
        let ids = try loadCatalog().tools.map(\.id)
        XCTAssertEqual(ids, ["notes","essay","lecture","research","slides",
                             "flash","cite","notebook","stem","clinical"])
    }

    func testOnlyNotebookIsResearcherGated() throws {
        for tool in try loadCatalog().tools {
            if tool.id == "notebook" {
                XCTAssertEqual(tool.requiredPlan, .researcher)
            } else {
                XCTAssertNil(tool.requiredPlan, "\(tool.id) should not be plan-gated")
            }
        }
    }

    func testEverySubtoolHasFieldsSystemAndTemplate() throws {
        for tool in try loadCatalog().tools {
            XCTAssertFalse(tool.subs.isEmpty, "\(tool.id) has no subtools")
            for sub in tool.subs {
                XCTAssertFalse(sub.fields.isEmpty, "\(tool.id)/\(sub.id) has no fields")
                XCTAssertFalse(sub.system.trimmingCharacters(in: .whitespaces).isEmpty,
                               "\(tool.id)/\(sub.id) has empty system")
                XCTAssertFalse(sub.promptTemplate.trimmingCharacters(in: .whitespaces).isEmpty,
                               "\(tool.id)/\(sub.id) has empty template")
                XCTAssertFalse(sub.icon.isEmpty)
            }
        }
    }

    /// The core drift check: every `{field}` in a template must be a declared field id.
    func testTemplatesOnlyReferenceDeclaredFields() throws {
        for tool in try loadCatalog().tools {
            for sub in tool.subs {
                let declared = Set(sub.fields.map(\.id))
                for ref in placeholders(in: sub.promptTemplate) {
                    XCTAssertTrue(declared.contains(ref),
                        "\(tool.id)/\(sub.id): template references undeclared field '\(ref)'")
                }
            }
        }
    }

    func testSelectFieldsHaveNonEmptyOptions() throws {
        for tool in try loadCatalog().tools {
            for sub in tool.subs {
                for field in sub.fields where field.type == .select {
                    XCTAssertFalse(field.options?.isEmpty ?? true,
                        "\(tool.id)/\(sub.id)/\(field.id): select has no options")
                }
            }
        }
    }

    func testSystemPromptsEmitXAIMarkersExceptJSONTools() throws {
        // slides and flash return raw JSON and intentionally omit the XAI block.
        let jsonOnly: Set<String> = ["slides", "flash"]
        for tool in try loadCatalog().tools where !jsonOnly.contains(tool.id) {
            for sub in tool.subs {
                XCTAssertTrue(sub.system.contains("##XAI##"),
                    "\(tool.id)/\(sub.id): system prompt is missing the ##XAI## block")
            }
        }
    }

    private func placeholders(in template: String) -> [String] {
        var found: [String] = []
        var i = template.startIndex
        while i < template.endIndex {
            if template[i] == "{", let close = template.range(of: "}", range: i..<template.endIndex) {
                found.append(String(template[template.index(after: i)..<close.lowerBound]))
                i = close.upperBound
            } else {
                i = template.index(after: i)
            }
        }
        return found
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `ToolCatalog.json is not bundled` (the resource does not exist yet).

- [ ] **Step 3: Author `NexGenStudy/Resources/ToolCatalog.json`**

Create the file with all 10 tools following the translation rules above. Read the three source files first:

```bash
cat ~/Downloads/NexGenStudy/NexGenStudy/Services/PromptEngine.swift
cat ~/Downloads/NexGenStudy/NexGenStudy/Views/Tools/ToolFormView.swift
sed -n '/clinical: {/,/^  },\{0,1\}$/p' ~/Documents/NexGen/Nexgen_study/src/frontend/public/index.html
```

The file's top-level shape:

```json
{
  "tools": [
    {
      "id": "notes",
      "title": "Study Notes Generator",
      "subtitle": "Transform any text, reading or topic into structured study notes",
      "icon": "note.text",
      "requiredPlan": null,
      "subs": [
        {
          "id": "from-text",
          "label": "Notes from Text",
          "icon": "doc.text",
          "fields": [
            {"id": "topic", "label": "Topic / Subject", "type": "text", "placeholder": "e.g. The French Revolution"},
            {"id": "level", "label": "Study Level", "type": "select",
             "options": ["GCSE / High School","Undergraduate Year 1-2","Undergraduate Year 3-4","Masters / Postgraduate","PhD / Research"]},
            {"id": "content", "label": "Text to Summarize", "type": "textarea",
             "placeholder": "Paste your text, reading or notes here...", "rows": 6}
          ],
          "system": "You are a world-class study tutor. Convert the provided text into beautifully structured, student-friendly study notes. Structure: # Main Title, ## Key Topics (2-5), bullet points for each (3-6 per section), **Key Terms** bolded with brief definitions, a Quick Summary section at the end. Calibrate depth to the study level provided. End with ##XAI## [how you structured this] [confidence and gaps] ##XAI##",
          "promptTemplate": "Study level: {level}. Topic: {topic}. Text: \"\"\"{content}\"\"\""
        }
      ]
    }
  ]
}
```

Author the remaining subtools the same way. The integrity test (Step 4) is the acceptance gate — keep editing until it is green. In particular:
- `notes/mindmap`, `research/counter`, and the optional `essay`/`stem`/`notebook` context fields use `[[ … ]]` segments matching the team app's conditional `buildPrompt()` branches.
- `notebook` sets `"requiredPlan": "RESEARCHER"` at the tool level.
- `slides` and `flash` system prompts contain no `##XAI##` (they return JSON) — the integrity test exempts exactly these two.

- [ ] **Step 4: Run the tests until green**

Run the test command. Fix the JSON until every `ToolCatalogIntegrityTests` case passes. Expected end state: all pass, including `testHasAllTenToolsInOrder`.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Resources/ToolCatalog.json NexGenStudyTests/ToolCatalogIntegrityTests.swift
git commit -m "feat: author the 10-tool catalog with integrity tests"
```

---

### Task 4: Catalog store

**Files:**
- Create: `NexGenStudy/Features/Tools/Models/ToolCatalogStore.swift`
- Modify: `NexGenStudy/Core/DI/DIContainer.swift`
- Test: `NexGenStudyTests/ToolCatalogStoreTests.swift`

**Interfaces:**
- Consumes: `ToolCatalog`, bundled JSON.
- Produces:
  - `final class ToolCatalogStore { let tools: [Tool]; init(bundle: Bundle = .main); func tool(id: String) -> Tool?; func subTool(tool: String, sub: String) -> (Tool, SubTool)? }`
  - `DIContainer.catalog: ToolCatalogStore` (built once).

Loading a malformed or missing catalog is a programmer error, not a runtime condition — the initializer traps with a clear message rather than vending an empty list, so a broken catalog fails loudly in development instead of shipping an empty grid.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class ToolCatalogStoreTests: XCTestCase {
    func testLoadsTheBundledCatalogWithTenTools() {
        let store = ToolCatalogStore()
        XCTAssertEqual(store.tools.count, 10)
        XCTAssertEqual(store.tools.first?.id, "notes")
    }

    func testLooksUpAToolById() {
        let store = ToolCatalogStore()
        XCTAssertEqual(store.tool(id: "clinical")?.title, "Nursing & Medicine")
        XCTAssertNil(store.tool(id: "nope"))
    }

    func testLooksUpASubtool() {
        let store = ToolCatalogStore()
        let pair = store.subTool(tool: "notes", sub: "from-text")
        XCTAssertEqual(pair?.0.id, "notes")
        XCTAssertEqual(pair?.1.id, "from-text")
        XCTAssertNil(store.subTool(tool: "notes", sub: "nope"))
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'ToolCatalogStore' in scope`.

- [ ] **Step 3: Write `ToolCatalogStore.swift`**

```swift
import Foundation

/// Loads the bundled tool catalog once and answers lookups against it.
final class ToolCatalogStore {
    let tools: [Tool]

    init(bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: "ToolCatalog", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            fatalError("ToolCatalog.json is missing from the app bundle.")
        }
        do {
            tools = try JSONDecoder().decode(ToolCatalog.self, from: data).tools
        } catch {
            fatalError("ToolCatalog.json failed to decode: \(error)")
        }
    }

    func tool(id: String) -> Tool? {
        tools.first { $0.id == id }
    }

    func subTool(tool: String, sub: String) -> (Tool, SubTool)? {
        guard let t = self.tool(id: tool), let s = t.subs.first(where: { $0.id == sub }) else { return nil }
        return (t, s)
    }
}
```

- [ ] **Step 4: Add it to `DIContainer`**

In `NexGenStudy/Core/DI/DIContainer.swift`, add the stored property:

```swift
    let authManager: AuthenticationManager
    let catalog: ToolCatalogStore

    private init() {
        authManager = AuthenticationManager()
        catalog = ToolCatalogStore()
    }
```

- [ ] **Step 5: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Features/Tools/Models/ToolCatalogStore.swift NexGenStudy/Core/DI/DIContainer.swift NexGenStudyTests/ToolCatalogStoreTests.swift
git commit -m "feat: add tool catalog store and wire into DI"
```

---

### Task 5: Tool grid

**Files:**
- Create: `NexGenStudy/Features/Tools/Views/ToolGridView.swift`
- Create: `NexGenStudy/Features/Tools/Views/ToolCardView.swift`

**Interfaces:**
- Consumes: `DIContainer.catalog`, `AuthenticationManager`, design tokens, `Tool`.
- Produces:
  - `ToolGridView()` — a `NavigationStack` root showing a 2-column grid of `ToolCardView`, each a `NavigationLink(value: Tool)` into `SubToolListView`. Destinations registered with `.navigationDestination(for: Tool.self)` and `.navigationDestination(for: SubToolRoute.self)`.
  - `ToolCardView(tool: Tool, locked: Bool)`.
  - `struct SubToolRoute: Hashable { let tool: Tool; let sub: SubTool }` (routing value used in Tasks 6–7). `Tool` and `SubTool` are already `Equatable`; add `Hashable` conformance via `id` in this file if the compiler needs it (they are value types of `Hashable` members, so synthesised `Hashable` works once declared).

There is no view-model here — the grid is a pure projection of `catalog.tools` and the user's plan. No unit test; behaviour is covered by the integrity test (catalog shape) and the store test (lookups).

- [ ] **Step 1: Add `Hashable` to the routing models**

At the bottom of `NexGenStudy/Features/Tools/Views/ToolGridView.swift` is fine, or in `ToolCatalog.swift`. Declare:

```swift
extension Tool: Hashable { static func == (l: Tool, r: Tool) -> Bool { l.id == r.id }; func hash(into h: inout Hasher) { h.combine(id) } }
extension SubTool: Hashable { static func == (l: SubTool, r: SubTool) -> Bool { l.id == r.id }; func hash(into h: inout Hasher) { h.combine(id) } }
```

If `Tool`/`SubTool` already synthesised `Equatable` in Task 1, replace those `==` with the id-based ones here to avoid duplicate conformance — keep a single `==` per type. (Simplest: in Task 1 the structs are `Equatable`; here add only `Hashable` with `hash(into:)` and drop the explicit `==`.)

- [ ] **Step 2: Write `ToolCardView.swift`**

```swift
import SwiftUI

/// A single tool tile in the grid.
struct ToolCardView: View {
    let tool: Tool
    let locked: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Image(systemName: tool.icon)
                    .font(.title2)
                    .foregroundStyle(AppColor.accent)
                Spacer()
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(AppColor.muted)
                }
            }
            Text(tool.title)
                .font(AppFont.headline())
                .foregroundStyle(AppColor.text)
                .multilineTextAlignment(.leading)
            Text(tool.subtitle)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.dim)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
        .padding(Spacing.lg)
        .background(AppColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                .stroke(AppColor.border, lineWidth: 1)
        )
        .opacity(locked ? 0.6 : 1)
    }
}
```

- [ ] **Step 3: Write `ToolGridView.swift`**

```swift
import SwiftUI

/// Root of the Tools tab: a grid of every catalog tool.
struct ToolGridView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    private let tools = DIContainer.shared.catalog.tools

    private let columns = [GridItem(.flexible(), spacing: Spacing.lg),
                           GridItem(.flexible(), spacing: Spacing.lg)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: Spacing.lg) {
                    ForEach(tools) { tool in
                        NavigationLink(value: tool) {
                            ToolCardView(tool: tool, locked: isLocked(tool))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Study Tools")
            .navigationDestination(for: Tool.self) { tool in
                SubToolListView(tool: tool)
            }
            .navigationDestination(for: SubToolRoute.self) { route in
                ToolFormView(tool: route.tool, subTool: route.sub)
            }
        }
    }

    private func isLocked(_ tool: Tool) -> Bool {
        guard let required = tool.requiredPlan, let plan = authManager.currentUser?.plan else {
            return tool.requiredPlan != nil
        }
        return plan.rank < required.rank
    }
}

struct SubToolRoute: Hashable {
    let tool: Tool
    let sub: SubTool
}
```

- [ ] **Step 4: Verify the project builds**

Run the test command. Expected: all existing tests still pass and the new views compile. `SubToolListView` and `ToolFormView` do not exist yet, so **this step will fail to compile** — that is expected; proceed to Task 6 and 7, then verify. To keep the tree building between tasks, add temporary stubs now at the top of Task 6/7 files, or accept a red build until Task 7 completes. Prefer: create empty stubs immediately:

```bash
# minimal stubs so the project compiles; replaced in Tasks 6 and 7
```

Create `NexGenStudy/Features/Tools/Views/SubToolListView.swift`:

```swift
import SwiftUI
struct SubToolListView: View { let tool: Tool; var body: some View { Text(tool.title) } }
```

Create `NexGenStudy/Features/Tools/Views/ToolFormView.swift`:

```swift
import SwiftUI
struct ToolFormView: View { let tool: Tool; let subTool: SubTool; var body: some View { Text(subTool.label) } }
```

Run the test command. Expected: all tests pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Tools/Views
git commit -m "feat: add tool grid with plan-gated lock badges"
```

---

### Task 6: Subtool list

**Files:**
- Modify: `NexGenStudy/Features/Tools/Views/SubToolListView.swift` (replace the stub)

**Interfaces:**
- Consumes: `Tool`, `SubTool`, `SubToolRoute`, design tokens.
- Produces: `SubToolListView(tool: Tool)` — a list of the tool's subtools, each a `NavigationLink(value: SubToolRoute(tool:sub:))`.

Single-subtool tools (`lecture`, `slides`, `flash`, `cite`) still render a one-row list — consistent navigation beats a special case, and the row still names the action.

- [ ] **Step 1: Replace the stub with the real view**

```swift
import SwiftUI

/// Lists the subtools of one tool. Tapping a row opens its form.
struct SubToolListView: View {
    let tool: Tool

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.md) {
                ForEach(tool.subs) { sub in
                    NavigationLink(value: SubToolRoute(tool: tool, sub: sub)) {
                        HStack(spacing: Spacing.md) {
                            Image(systemName: sub.icon)
                                .foregroundStyle(AppColor.accent)
                                .frame(width: 26)
                            Text(sub.label)
                                .font(AppFont.callout())
                                .foregroundStyle(AppColor.text)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(AppColor.muted)
                        }
                        .padding(Spacing.lg)
                        .background(AppColor.surface)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                                .stroke(AppColor.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(Spacing.lg)
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .navigationTitle(tool.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
```

- [ ] **Step 2: Verify the project builds**

Run the test command. Expected: all tests pass.

- [ ] **Step 3: Commit**

```bash
git add NexGenStudy/Features/Tools/Views/SubToolListView.swift
git commit -m "feat: add subtool list"
```

---

### Task 7: Dynamic tool form

**Files:**
- Modify: `NexGenStudy/Features/Tools/Views/ToolFormView.swift` (replace the stub)
- Create: `NexGenStudy/Features/Tools/Views/DynamicFieldView.swift`
- Create: `NexGenStudy/Features/Tools/ViewModels/ToolFormViewModel.swift`
- Test: `NexGenStudyTests/ToolFormViewModelTests.swift`

**Interfaces:**
- Consumes: `Tool`, `SubTool`, `Field`, `PromptTemplate`, `AppConfig`, design tokens.
- Produces:
  - `@MainActor final class ToolFormViewModel: ObservableObject` with `@Published var values: [String: String]`, `init(subTool: SubTool)` (seeds each field id to "", and each `select` field to its first option), `var canGenerate: Bool` (every non-optional field non-empty), `func builtPrompt() -> String` (`PromptTemplate.render(subTool.promptTemplate, with: values)`), `var promptTooLong: Bool` (built prompt exceeds `AppConfig.maxPromptCharacters`).
  - `DynamicFieldView(field: Field, value: Binding<String>)` — renders text / textarea / select / upload. In P2, `upload` renders as a textarea with a note "Paste text (file upload arrives in P4)"; the real importer is P4.
  - `ToolFormView(tool: Tool, subTool: SubTool)` — builds the form; a Generate button whose action is a no-op placeholder in P2 (real generation is P3). Disabled unless `canGenerate && !promptTooLong`.

- [ ] **Step 1: Write the failing view-model test**

```swift
import XCTest
@testable import NexGenStudy

@MainActor
final class ToolFormViewModelTests: XCTestCase {

    private func subTool(fields: [Field], template: String = "Topic: {topic}") -> SubTool {
        SubTool(id: "s", label: "S", icon: "x", fields: fields, system: "sys", promptTemplate: template)
    }

    private func field(_ id: String, _ type: FieldType, optional: Bool = false, options: [String]? = nil) -> Field {
        let json = """
        {"id":"\(id)","label":"\(id)","type":"\(type.rawValue)"\(optional ? ",\"optional\":true" : "")\(options != nil ? ",\"options\":\(String(data: try! JSONEncoder().encode(options), encoding: .utf8)!)" : "")}
        """
        return try! JSONDecoder().decode(Field.self, from: Data(json.utf8))
    }

    func testSeedsSelectFieldsToFirstOption() {
        let vm = ToolFormViewModel(subTool: subTool(fields: [field("level", .select, options: ["A","B"])]))
        XCTAssertEqual(vm.values["level"], "A")
    }

    func testSeedsTextFieldsToEmpty() {
        let vm = ToolFormViewModel(subTool: subTool(fields: [field("topic", .text)]))
        XCTAssertEqual(vm.values["topic"], "")
    }

    func testCannotGenerateUntilRequiredFieldsFilled() {
        let vm = ToolFormViewModel(subTool: subTool(fields: [field("topic", .text)]))
        XCTAssertFalse(vm.canGenerate)
        vm.values["topic"] = "WW2"
        XCTAssertTrue(vm.canGenerate)
    }

    func testOptionalFieldsDoNotBlockGeneration() {
        let vm = ToolFormViewModel(subTool: subTool(
            fields: [field("topic", .text), field("focus", .text, optional: true)]))
        vm.values["topic"] = "WW2"
        XCTAssertTrue(vm.canGenerate)
    }

    func testBuiltPromptUsesTheTemplate() {
        let vm = ToolFormViewModel(subTool: subTool(
            fields: [field("topic", .text)], template: "Topic: {topic}"))
        vm.values["topic"] = "WW2"
        XCTAssertEqual(vm.builtPrompt(), "Topic: WW2")
    }

    func testPromptTooLongWhenOverTheServerCap() {
        let vm = ToolFormViewModel(subTool: subTool(
            fields: [field("topic", .text)], template: "{topic}"))
        vm.values["topic"] = String(repeating: "x", count: AppConfig.maxPromptCharacters + 1)
        XCTAssertTrue(vm.promptTooLong)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'ToolFormViewModel' in scope`.

- [ ] **Step 3: Write `ToolFormViewModel.swift`**

```swift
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
```

- [ ] **Step 4: Write `DynamicFieldView.swift`**

```swift
import SwiftUI

/// Renders one catalog field bound to its value string.
struct DynamicFieldView: View {
    let field: Field
    @Binding var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(field.label.uppercased())
                .font(AppFont.caption())
                .foregroundStyle(AppColor.dim)

            switch field.type {
            case .text:
                styledInput { TextField(field.placeholder ?? "", text: $value) }
            case .select:
                selectMenu
            case .textarea, .upload:
                textArea
            }

            if field.type == .upload {
                Text("Paste text below (file upload arrives in a later release).")
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
            }
        }
    }

    private var selectMenu: some View {
        Menu {
            ForEach(field.options ?? [], id: \.self) { option in
                Button(option) { value = option }
            }
        } label: {
            HStack {
                Text(value.isEmpty ? (field.placeholder ?? "Select") : value)
                    .foregroundStyle(AppColor.text)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .foregroundStyle(AppColor.muted)
            }
            .padding(Spacing.md)
            .background(AppColor.panel)
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
            .overlay(RoundedRectangle(cornerRadius: Radius.sm).stroke(AppColor.border, lineWidth: 1))
        }
    }

    private var textArea: some View {
        ZStack(alignment: .topLeading) {
            if value.isEmpty, let placeholder = field.placeholder {
                Text(placeholder)
                    .font(AppFont.body())
                    .foregroundStyle(AppColor.muted)
                    .padding(Spacing.md + 2)
            }
            TextEditor(text: $value)
                .font(AppFont.body())
                .foregroundStyle(AppColor.text)
                .frame(minHeight: CGFloat((field.rows ?? 4) * 22))
                .scrollContentBackground(.hidden)
                .padding(Spacing.sm)
        }
        .background(AppColor.panel)
        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
        .overlay(RoundedRectangle(cornerRadius: Radius.sm).stroke(AppColor.border, lineWidth: 1))
    }

    private func styledInput<V: View>(@ViewBuilder _ input: () -> V) -> some View {
        input()
            .font(AppFont.body())
            .foregroundStyle(AppColor.text)
            .padding(Spacing.md)
            .background(AppColor.panel)
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
            .overlay(RoundedRectangle(cornerRadius: Radius.sm).stroke(AppColor.border, lineWidth: 1))
    }
}
```

- [ ] **Step 5: Replace the `ToolFormView` stub**

```swift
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

                if viewModel.promptTooLong {
                    InlineErrorBanner(message: "That input is too long. Please shorten it.")
                }

                PrimaryButton(title: "Generate",
                              isEnabled: viewModel.canGenerate && !viewModel.promptTooLong) {
                    // P3: call AIAPIService with viewModel.builtPrompt() + subTool.system.
                }
            }
            .padding(Spacing.lg)
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .navigationTitle(subTool.label)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func binding(for id: String) -> Binding<String> {
        Binding(
            get: { viewModel.values[id] ?? "" },
            set: { viewModel.values[id] = $0 }
        )
    }
}
```

- [ ] **Step 6: Run the tests to verify they pass**

Run the test command. Expected: all pass.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/Features/Tools NexGenStudyTests/ToolFormViewModelTests.swift
git commit -m "feat: add dynamic tool form and view model"
```

---

### Task 8: Show the grid from the router

**Files:**
- Modify: `NexGenStudy/App/ContentView.swift`
- Delete: `NexGenStudy/Features/Tools/Views/ToolGridPlaceholderView.swift`

**Interfaces:**
- Consumes: `ToolGridView`.
- Produces: the authenticated route now renders `ToolGridView` instead of the placeholder. The full three-tab `MainTabView` is added in P3; for P2 the Tools grid is the signed-in surface (sign-out moves to Settings in P6, so keep a temporary sign-out affordance).

- [ ] **Step 1: Point the router at the grid**

In `ContentView.swift`, change the `.authenticated` case:

```swift
                case .authenticated:
                    ToolGridView()
                        .transition(.opacity)
```

- [ ] **Step 2: Preserve a sign-out path**

`ToolGridView`'s toolbar gains a temporary sign-out button until Settings lands in P6. Add to the `NavigationStack`'s `ScrollView` in `ToolGridView.swift`:

```swift
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await authManager.signOut() }
                    } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                    }
                    .tint(AppColor.accent)
                }
            }
```

- [ ] **Step 3: Delete the placeholder**

```bash
rm NexGenStudy/Features/Tools/Views/ToolGridPlaceholderView.swift
```

- [ ] **Step 4: Run the full suite**

Run the test command. Expected: all tests pass, project builds with the placeholder removed.

- [ ] **Step 5: Manual smoke check**

Build and run in the simulator. Confirm by hand: after sign-in the tool grid shows 10 cards; `NexGen Notebook` shows a lock badge on a Trial account; tapping a tool opens its subtool list; tapping a subtool opens a form whose fields match the tool; the Generate button stays disabled until required fields are filled and does nothing when tapped (generation is P3).

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/App/ContentView.swift NexGenStudy/Features/Tools/Views/ToolGridView.swift
git commit -m "feat: show the tool grid after sign-in, replacing the placeholder"
```

---

### Task 9: Refresh the knowledge graph

- [ ] **Step 1: Rebuild**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
graphify update .
```

Expected: node count rises to include `ToolCatalogStore`, `ToolFormViewModel`, `PromptTemplate`, `ToolGridView`.

- [ ] **Step 2: Commit if tracked**

`graphify-out/` is gitignored; nothing to commit. The graph exists on disk for the CLAUDE.md rule. Done.

---

## Phase exit criteria

P2 is complete when:

1. `xcodebuild test` passes, including all `ToolCatalogIntegrityTests` (10 tools, templates reference only declared fields, selects have options, XAI markers present except slides/flash).
2. The signed-in app shows a 10-tool grid; Notebook is lock-badged for non-Researchers.
3. Every subtool opens a form whose fields, pickers, and placeholders match the tool.
4. Generate is correctly enabled/disabled by required fields and prompt length, and is inert (generation is P3).
5. `PromptTemplate` reproduces the web `promptFn` output for the worked example.

## What comes next

- **P3** — `AIAPIService.generate`, `OutputView` (markdown + collapsible XAI), usage pill, and the `MainTabView` three-tab shell. Wires the Generate button to real output.
- **P4** — flashcards, PDF/DOCX/PPTX export, file-upload text extraction (replaces the P2 `upload`-as-textarea note).
- **P4.5** — offline saved outputs + Saved tab.
