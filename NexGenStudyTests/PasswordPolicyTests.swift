import XCTest
@testable import NexGenStudy

final class PasswordPolicyTests: XCTestCase {
    func testAcceptsAPasswordMeetingEveryServerRule() {
        XCTAssertNil(PasswordPolicy.validate("Passw0rd"))
    }

    func testRejectsShortPasswords() {
        XCTAssertNotNil(PasswordPolicy.validate("Pas1a"))
    }

    func testRejectsMissingUppercase() {
        XCTAssertNotNil(PasswordPolicy.validate("passw0rdd"))
    }

    func testRejectsMissingLowercase() {
        XCTAssertNotNil(PasswordPolicy.validate("PASSW0RDD"))
    }

    func testRejectsMissingDigit() {
        XCTAssertNotNil(PasswordPolicy.validate("Passworddd"))
    }
}
