import XCTest
@testable import NexGenStudy

final class QRCodeGeneratorTests: XCTestCase {
    func testProducesANonEmptyImageForAnOtpauthURL() {
        let image = QRCodeGenerator.image(from: "otpauth://totp/NexGen?secret=ABC123")
        XCTAssertNotNil(image)
        XCTAssertGreaterThan(image?.size.width ?? 0, 0)
    }

    func testEmptyStringStillReturnsAnImageOrNilNotCrash() {
        _ = QRCodeGenerator.image(from: "")
    }
}
