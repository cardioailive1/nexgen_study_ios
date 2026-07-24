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
