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
