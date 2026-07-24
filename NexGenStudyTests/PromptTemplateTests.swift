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
        let out = PromptTemplate.render("A[[. Focus: {focus}]]B", with: ["focus": "causes"])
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
