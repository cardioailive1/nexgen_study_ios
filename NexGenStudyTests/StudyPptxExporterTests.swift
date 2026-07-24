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
        XCTAssertEqual(data.prefix(2), Data([0x50, 0x4B]))
    }
}
