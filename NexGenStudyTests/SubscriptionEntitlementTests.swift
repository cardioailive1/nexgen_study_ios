import XCTest
@testable import NexGenStudy

final class SubscriptionEntitlementTests: XCTestCase {
    func testMapsProductIDsToPlans() {
        XCTAssertEqual(SubscriptionEntitlement.plan(forProductID: "nexgen.study.scholar.monthly"), .scholar)
        XCTAssertEqual(SubscriptionEntitlement.plan(forProductID: "nexgen.study.researcher.monthly"), .researcher)
        XCTAssertNil(SubscriptionEntitlement.plan(forProductID: "nope"))
    }

    func testHighestPlanPicksResearcherOverScholar() {
        let ids = ["nexgen.study.scholar.monthly", "nexgen.study.researcher.monthly"]
        XCTAssertEqual(SubscriptionEntitlement.highestPlan(fromProductIDs: ids), .researcher)
    }

    func testHighestPlanNilWhenNoneOwned() {
        XCTAssertNil(SubscriptionEntitlement.highestPlan(fromProductIDs: []))
    }

    func testStudyProductPlanAndName() {
        XCTAssertEqual(StudyProduct.scholar.plan, .scholar)
        XCTAssertEqual(StudyProduct.researcher.plan, .researcher)
        XCTAssertFalse(StudyProduct.scholar.displayName.isEmpty)
    }
}
