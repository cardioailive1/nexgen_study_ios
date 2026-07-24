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
