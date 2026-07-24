# NexGenStudy-IOS — P4.5: Offline Saved Outputs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a student save any generated output to the device and reopen it offline from the Saved tab — matching the team app's feature our plan originally lacked.

**Architecture:** `SavedOutputStore` persists a capped, newest-first list in `UserDefaults`. `OutputView` gains a Save action. `SavedListView` (replacing the P3 placeholder) lists saved items, supports swipe-to-delete, and reopens an item through `OutputRouterView` by round-tripping its content back through `GenerationResult.from`, so saved flashcards reopen as decks and saved markdown reopens with its XAI panel.

**Tech Stack:** Swift 5, SwiftUI, iOS 17+, XCTest. No new dependencies.

## Global Constraints

- Deployment target 17.0, Swift 5.0, dev team `W9464NC4J7`, bundle id `com.W9464NC4J7.nexgenstudy`.
- No new dependencies. Foundation, SwiftUI, XCTest only.
- Project root `/Users/rishinandan/Documents/NexGen/NexGenStudy-IOS`. Sources under `NexGenStudy/`, tests under `NexGenStudyTests/`. Filesystem-synchronised groups — **do not edit `project.pbxproj`.**
- Test/verify command:
  `xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`
- Every file opens with a one-line `///` responsibility comment.
- Persist with `UserDefaults`, one key, JSON `.iso8601` dates, newest-first, hard cap 100 (oldest dropped past the cap). This is a deliberate ceiling — a bounded list of small text blobs does not need Core Data.
- A saved item stores the full generation text so reopening reconstructs the exact `GenerationResult` via `GenerationResult.from`, including the `##XAI##` split and the `flash` JSON.

---

### Task 1: Saved output model and store

**Files:**
- Create: `NexGenStudy/Features/Saved/Models/SavedOutput.swift`
- Create: `NexGenStudy/Features/Saved/Models/SavedOutputStore.swift`
- Modify: `NexGenStudy/Core/DI/DIContainer.swift`
- Test: `NexGenStudyTests/SavedOutputStoreTests.swift`

**Interfaces:**
- Consumes: `GenerationResult`.
- Produces:
  - `struct SavedOutput: Codable, Identifiable, Hashable { let id: UUID; let tool: String; let subTool: String; let title: String; let content: String; let createdAt: Date }`
  - `extension SavedOutput { init(result: GenerationResult); var result: GenerationResult }` — `init(result:)` derives the title (first markdown heading, else `"<subTool> · <short date>"`) and joins body + `##XAI##` + xai into `content`; `result` re-splits `content` through `GenerationResult.from`.
  - `final class SavedOutputStore { init(defaults: UserDefaults = .standard, key: String = "nexgen_saved_outputs"); func save(_ result: GenerationResult); func all() -> [SavedOutput]; func delete(id: UUID); func deleteAll() }`
  - `DIContainer.savedStore: SavedOutputStore`.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class SavedOutputStoreTests: XCTestCase {

    private var defaults: UserDefaults!
    private let key = "test_saved_outputs"

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "SavedOutputStoreTests")!
        defaults.removePersistentDomain(forName: "SavedOutputStoreTests")
    }

    private func store() -> SavedOutputStore {
        SavedOutputStore(defaults: defaults, key: key)
    }

    private func result(body: String, xai: String = "", tool: String = "notes") -> GenerationResult {
        GenerationResult(tool: tool, subTool: "from-text", body: body, xai: xai)
    }

    func testSaveThenReadRoundTrips() {
        let store = store()
        store.save(result(body: "# Heading\nBody"))
        let all = store.all()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].tool, "notes")
    }

    func testTitleUsesFirstHeading() {
        let store = store()
        store.save(result(body: "# French Revolution\nText"))
        XCTAssertEqual(store.all().first?.title, "French Revolution")
    }

    func testTitleFallsBackWhenNoHeading() {
        let store = store()
        store.save(result(body: "just a paragraph, no heading"))
        XCTAssertTrue(store.all().first?.title.hasPrefix("from-text") == true)
    }

    func testReopenReconstructsBodyAndXAI() {
        let store = store()
        store.save(result(body: "Body text", xai: "My reasoning"))
        let reopened = try? XCTUnwrap(store.all().first).result
        XCTAssertEqual(reopened?.body, "Body text")
        XCTAssertEqual(reopened?.xai, "My reasoning")
        XCTAssertTrue(reopened?.hasXAI == true)
    }

    func testNewestFirst() {
        let store = store()
        store.save(result(body: "# First"))
        store.save(result(body: "# Second"))
        XCTAssertEqual(store.all().map(\.title), ["Second", "First"])
    }

    func testCapAt100DropsOldest() {
        let store = store()
        for i in 1...105 { store.save(result(body: "# Note \(i)")) }
        let all = store.all()
        XCTAssertEqual(all.count, 100)
        XCTAssertEqual(all.first?.title, "Note 105")
        XCTAssertFalse(all.contains { $0.title == "Note 5" })
    }

    func testDeleteById() {
        let store = store()
        store.save(result(body: "# Keep"))
        store.save(result(body: "# Remove"))
        let removeID = try! XCTUnwrap(store.all().first { $0.title == "Remove" }).id
        store.delete(id: removeID)
        XCTAssertEqual(store.all().map(\.title), ["Keep"])
    }

    func testDeleteAll() {
        let store = store()
        store.save(result(body: "# A"))
        store.deleteAll()
        XCTAssertTrue(store.all().isEmpty)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'SavedOutputStore' in scope`.

- [ ] **Step 3: Write `SavedOutput.swift`**

```swift
import Foundation

/// A generation the user saved to the device.
struct SavedOutput: Codable, Identifiable, Hashable {
    let id: UUID
    let tool: String
    let subTool: String
    let title: String
    let content: String
    let createdAt: Date
}

extension SavedOutput {
    /// Builds a saved record from a finished generation. The title is the first
    /// markdown heading, or the subtool id plus a short date when there is none.
    /// `content` keeps the XAI block so reopening restores it.
    init(result: GenerationResult) {
        self.id = UUID()
        self.tool = result.tool
        self.subTool = result.subTool
        self.createdAt = Date()
        self.content = result.hasXAI
            ? "\(result.body)\n##XAI##\n\(result.xai)"
            : result.body
        self.title = SavedOutput.deriveTitle(body: result.body, subTool: result.subTool)
    }

    /// Reconstructs the generation for display, re-splitting the XAI block.
    var result: GenerationResult {
        GenerationResult.from(rawText: content, tool: tool, subTool: subTool)
    }

    private static func deriveTitle(body: String, subTool: String) -> String {
        for line in body.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("# ") { return String(trimmed.dropFirst(2)) }
            if trimmed.hasPrefix("## ") { return String(trimmed.dropFirst(3)) }
        }
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return "\(subTool) · \(formatter.string(from: Date()))"
    }
}
```

- [ ] **Step 4: Write `SavedOutputStore.swift`**

```swift
import Foundation

/// Persists saved outputs in UserDefaults: newest-first, capped at 100.
final class SavedOutputStore {
    // ponytail: UserDefaults list, hard cap 100. Move to a file or Core Data
    // only if saved outputs grow large or need querying.
    private let defaults: UserDefaults
    private let key: String
    private let cap = 100

    private let encoder: JSONEncoder = {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }()

    init(defaults: UserDefaults = .standard, key: String = "nexgen_saved_outputs") {
        self.defaults = defaults
        self.key = key
    }

    func save(_ result: GenerationResult) {
        var items = all()
        items.insert(SavedOutput(result: result), at: 0)
        if items.count > cap { items = Array(items.prefix(cap)) }
        persist(items)
    }

    func all() -> [SavedOutput] {
        guard let data = defaults.data(forKey: key),
              let items = try? decoder.decode([SavedOutput].self, from: data) else {
            return []
        }
        return items
    }

    func delete(id: UUID) {
        persist(all().filter { $0.id != id })
    }

    func deleteAll() {
        defaults.removeObject(forKey: key)
    }

    private func persist(_ items: [SavedOutput]) {
        if let data = try? encoder.encode(items) {
            defaults.set(data, forKey: key)
        }
    }
}
```

- [ ] **Step 5: Add to `DIContainer`**

```swift
    let authManager: AuthenticationManager
    let catalog: ToolCatalogStore
    let savedStore: SavedOutputStore

    private init() {
        authManager = AuthenticationManager()
        catalog = ToolCatalogStore()
        savedStore = SavedOutputStore()
    }
```

- [ ] **Step 6: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/Features/Saved/Models NexGenStudy/Core/DI/DIContainer.swift NexGenStudyTests/SavedOutputStoreTests.swift
git commit -m "feat: add saved output model and UserDefaults store"
```

---

### Task 2: Save action on the output view

**Files:**
- Modify: `NexGenStudy/Features/Output/Views/OutputView.swift`

**Interfaces:**
- Consumes: `DIContainer.savedStore`.
- Produces: `OutputView` gains a Save button (in the header row next to Copy) that stores the result and confirms with a transient "Saved" label. A `readOnly` flag suppresses the Save button when the view is already showing a saved item (avoids re-saving duplicates).

- [ ] **Step 1: Add a `readOnly` flag and Save control**

Change the `OutputView` declaration to accept an optional flag (default false):

```swift
struct OutputView: View {
    let result: GenerationResult
    var readOnly: Bool = false
```

Add state:

```swift
    @State private var saved = false
```

In the `header`, after the Copy button, add (only when not read-only):

```swift
            if !readOnly {
                Button {
                    DIContainer.shared.savedStore.save(result)
                    withAnimation { saved = true }
                } label: {
                    Label(saved ? "Saved" : "Save", systemImage: saved ? "checkmark" : "bookmark")
                        .font(AppFont.caption())
                        .foregroundStyle(saved ? AppColor.success : AppColor.text)
                }
                .disabled(saved)
            }
```

- [ ] **Step 2: Verify the project builds**

Run the test command. Expected: all tests pass.

- [ ] **Step 3: Commit**

```bash
git add NexGenStudy/Features/Output/Views/OutputView.swift
git commit -m "feat: add Save action to the output view"
```

---

### Task 3: Saved tab list

**Files:**
- Modify: `NexGenStudy/Features/Saved/Views/SavedListView.swift` (replace the P3 placeholder)

**Interfaces:**
- Consumes: `DIContainer.savedStore`, `SavedOutput`, `OutputRouterView`, design tokens.
- Produces: `SavedListView` — reads the store on appear, lists rows (title, tool, date) newest-first, swipe-to-delete, an empty state when there are none, and a `navigationDestination(for: SavedOutput.self)` that reopens the item through `OutputRouterView(result: saved.result, readOnly: true)`.

`OutputRouterView` needs a `readOnly` pass-through so a reopened item is not re-savable. Update it to forward the flag.

- [ ] **Step 1: Forward `readOnly` through `OutputRouterView`**

```swift
struct OutputRouterView: View {
    let result: GenerationResult
    var readOnly: Bool = false

    var body: some View {
        if result.tool == "flash" {
            FlashcardDeckView(rawJSON: result.body)
        } else {
            OutputView(result: result, readOnly: readOnly)
        }
    }
}
```

- [ ] **Step 2: Replace `SavedListView`**

```swift
import SwiftUI

/// The Saved tab: locally stored outputs, newest first.
struct SavedListView: View {
    @State private var items: [SavedOutput] = []

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Saved")
            .navigationDestination(for: SavedOutput.self) { saved in
                OutputRouterView(result: saved.result, readOnly: true)
            }
        }
        .onAppear(perform: reload)
    }

    private var list: some View {
        List {
            ForEach(items) { item in
                NavigationLink(value: item) {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(item.title)
                            .font(AppFont.callout())
                            .foregroundStyle(AppColor.text)
                            .lineLimit(1)
                        Text("\(item.tool.capitalized) · \(item.createdAt.formatted(date: .abbreviated, time: .shortened))")
                            .font(AppFont.caption())
                            .foregroundStyle(AppColor.muted)
                    }
                }
                .listRowBackground(AppColor.surface)
            }
            .onDelete(perform: delete)
        }
        .scrollContentBackground(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "bookmark")
                .font(.largeTitle)
                .foregroundStyle(AppColor.muted)
            Text("Saved outputs will appear here.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func reload() {
        items = DIContainer.shared.savedStore.all()
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            DIContainer.shared.savedStore.delete(id: items[index].id)
        }
        reload()
    }
}
```

- [ ] **Step 3: Run the full suite**

Run the test command. Expected: all tests pass.

- [ ] **Step 4: Manual smoke check**

Build and run. Generate an output, tap Save (label flips to "Saved"). Open the Saved tab — the item is listed newest-first; tapping it reopens the formatted output with its XAI panel and no Save button; swipe-to-delete removes it. Save a `flash` output and confirm it reopens as a flip deck.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Saved/Views/SavedListView.swift NexGenStudy/Features/Output/Views/OutputRouterView.swift
git commit -m "feat: add saved outputs list to the Saved tab"
```

---

### Task 4: Refresh the knowledge graph

- [ ] **Step 1: Rebuild**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
graphify update .
```

Expected: nodes include `SavedOutput`, `SavedOutputStore`, and the real `SavedListView`. `graphify-out/` is gitignored; nothing to commit.

---

## Phase exit criteria

P4.5 is complete when:

1. `xcodebuild test` passes, including the store round-trip, title-derivation, cap-at-100 and delete tests.
2. Save on an output stores it; the Saved tab lists it newest-first.
3. Reopening a saved item restores the body and XAI (markdown) or the deck (flash), with no re-save button.
4. Swipe-to-delete removes an item; the list survives an app relaunch.

## What comes next

- **P5** — StoreKit `SubscriptionManager` + `apple-verify` backend route + upgrade wall.
- **P6** — full Settings (MFA management, privacy, data export, delete account), replacing the minimal Account view.
- **P7** — assets, app icon, App Store metadata, submission prep.
