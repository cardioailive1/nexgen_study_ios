import SwiftUI
import XCTest
@testable import NexGenStudy

final class ColorPaletteTests: XCTestCase {
    func testHexInitProducesExpectedComponents() {
        let color = Color(hex: 0x00C8FF)
        let components = UIColor(color).cgColor.components ?? []
        XCTAssertEqual(components.count, 4)
        XCTAssertEqual(components[0], 0.0, accuracy: 0.01)
        XCTAssertEqual(components[1], 200.0 / 255.0, accuracy: 0.01)
        XCTAssertEqual(components[2], 1.0, accuracy: 0.01)
        XCTAssertEqual(components[3], 1.0, accuracy: 0.01)
    }

    func testHexInitAppliesAlpha() {
        let color = Color(hex: 0x00C8FF, alpha: 0.2)
        let alpha = UIColor(color).cgColor.alpha
        XCTAssertEqual(alpha, 0.2, accuracy: 0.01)
    }
}
