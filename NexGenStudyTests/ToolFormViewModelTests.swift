import XCTest
@testable import NexGenStudy

@MainActor
final class ToolFormViewModelTests: XCTestCase {

    private func subTool(fields: [Field], template: String = "Topic: {topic}") -> SubTool {
        SubTool(id: "s", label: "S", icon: "x", fields: fields, system: "sys", promptTemplate: template)
    }

    private func field(_ id: String, _ type: FieldType, optional: Bool = false, options: [String]? = nil) -> Field {
        var dict: [String: Any] = ["id": id, "label": id, "type": type.rawValue]
        if optional { dict["optional"] = true }
        if let options { dict["options"] = options }
        let data = try! JSONSerialization.data(withJSONObject: dict)
        return try! JSONDecoder().decode(Field.self, from: data)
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
