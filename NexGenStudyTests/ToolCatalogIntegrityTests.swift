import XCTest
@testable import NexGenStudy

final class ToolCatalogIntegrityTests: XCTestCase {

    private func loadCatalog() throws -> ToolCatalog {
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: "ToolCatalog", withExtension: "json"),
            "ToolCatalog.json is not bundled")
        let data = try Data(contentsOf: url)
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
