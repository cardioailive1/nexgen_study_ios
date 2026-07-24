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
