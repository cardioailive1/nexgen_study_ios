import XCTest
@testable import NexGenStudy

final class UserEntityTests: XCTestCase {

    private func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .nexgenISO8601   // same strategy the app uses
        return d
    }

    func testDecodesTheLoginResponseShape() throws {
        let json = """
        {"user":{"id":"u1","email":"a@b.com","fullName":"Alex Morgan",
        "plan":"SCHOLAR","mfaEnabled":false}}
        """.data(using: .utf8)!
        let response = try decoder().decode(UserResponse.self, from: json)
        XCTAssertEqual(response.user.id, "u1")
        XCTAssertEqual(response.user.fullName, "Alex Morgan")
        XCTAssertEqual(response.user.plan, .scholar)
        XCTAssertFalse(response.user.mfaEnabled)
    }

    func testDecodesTheFullMeResponseShape() throws {
        let json = """
        {"user":{"id":"u1","email":"a@b.com","fullName":"Alex","plan":"TRIAL",
        "mfaEnabled":true,"emailVerified":false,"trialEndsAt":"2026-08-01T00:00:00.000Z",
        "dailyUsageCount":2,"totalGenerations":11}}
        """.data(using: .utf8)!
        let user = try decoder().decode(UserResponse.self, from: json).user
        XCTAssertEqual(user.plan, .trial)
        XCTAssertEqual(user.dailyUsageCount, 2)
        XCTAssertEqual(user.totalGenerations, 11)
        XCTAssertNotNil(user.trialEndsAt)
    }

    func testTrialDaysRemainingRoundsUpAndFloorsAtZero() {
        let future = Date().addingTimeInterval(3 * 24 * 3600 + 60)
        let past   = Date().addingTimeInterval(-3600)
        XCTAssertEqual(UserEntity.fixture(trialEndsAt: future).trialDaysRemaining, 4)
        XCTAssertEqual(UserEntity.fixture(trialEndsAt: past).trialDaysRemaining, 0)
        XCTAssertNil(UserEntity.fixture(trialEndsAt: nil).trialDaysRemaining)
    }

    func testPlanRankOrdersTrialBelowScholarBelowResearcher() {
        XCTAssertLessThan(Plan.trial.rank, Plan.scholar.rank)
        XCTAssertLessThan(Plan.scholar.rank, Plan.researcher.rank)
    }

    // The subscription gate hinges on this: only paid tiers (and internal admin)
    // reach the app; trial — the backend's unpaid default — hits the wall.
    func testPlanIsActiveOnlyForPaidTiersAndAdmin() {
        XCTAssertFalse(Plan.trial.isActive)
        XCTAssertTrue(Plan.scholar.isActive)
        XCTAssertTrue(Plan.researcher.isActive)
        XCTAssertTrue(Plan.admin.isActive)
    }
}

private extension UserEntity {
    static func fixture(trialEndsAt: Date?) -> UserEntity {
        UserEntity(id: "u1", email: "a@b.com", fullName: "Alex", plan: .trial,
                   mfaEnabled: false, emailVerified: nil, trialEndsAt: trialEndsAt,
                   dailyUsageCount: nil, totalGenerations: nil)
    }
}
