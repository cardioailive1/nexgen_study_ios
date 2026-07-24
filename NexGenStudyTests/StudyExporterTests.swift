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
        XCTAssertGreaterThan(data.count, 500)
        XCTAssertEqual(data.prefix(4), Data("%PDF".utf8))
    }

    func testWordProducesADocFile() throws {
        let url = try XCTUnwrap(StudyExporter.word(title: "Notes", markdown: "# Title\n- point"))
        XCTAssertEqual(url.pathExtension, "doc")
        let html = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(html.contains("schemas-microsoft-com:office:word"))
    }
}
