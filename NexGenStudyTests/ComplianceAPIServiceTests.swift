import XCTest
@testable import NexGenStudy

private final class ComplianceMockClient: APIClientProtocol {
    var json = ""
    var raw = Data()
    var error: Error?
    private(set) var paths: [String] = []
    private(set) var lastBody: Data?

    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        paths.append(endpoint.path); lastBody = endpoint.body
        if let error { throw error }
        return try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }
    func send(_ endpoint: Endpoint) async throws { paths.append(endpoint.path); lastBody = endpoint.body; if let error { throw error } }
    func sendForData(_ endpoint: Endpoint) async throws -> Data { paths.append(endpoint.path); if let error { throw error }; return raw }
}

final class ComplianceAPIServiceTests: XCTestCase {

    func testDecodesPrivacyNotice() async throws {
        let client = ComplianceMockClient()
        client.json = #"""
        {"dataController":"Corverxis","contact":"a@b.com","governingLaw":"Delaware",
         "lastUpdated":"2025-07-01","standards":["GDPR"],"dataRetentionDays":365,
         "rights":["Access"],
         "thirdParties":[{"name":"Stripe","purpose":"pay","dataShared":"email","policyUrl":"https://s"}]}
        """#
        let notice = try await ComplianceAPIService(client: client).privacyNotice()
        XCTAssertEqual(notice.dataController, "Corverxis")
        XCTAssertEqual(notice.thirdParties.first?.name, "Stripe")
        XCTAssertEqual(client.paths.first, APIEndpoints.Compliance.privacyNotice)
    }

    func testExportReturnsRawBytes() async throws {
        let client = ComplianceMockClient()
        client.raw = Data("{\"subject\":{}}".utf8)
        let data = try await ComplianceAPIService(client: client).exportData()
        XCTAssertEqual(data, Data("{\"subject\":{}}".utf8))
        XCTAssertEqual(client.paths.first, APIEndpoints.Compliance.dataExport)
    }

    func testDeleteAccountHitsTheRoute() async throws {
        let client = ComplianceMockClient()
        try await ComplianceAPIService(client: client).deleteAccount()
        XCTAssertEqual(client.paths.first, APIEndpoints.Compliance.deleteAccount)
    }

    func testConsentPostsTheFlag() async throws {
        let client = ComplianceMockClient()
        try await ComplianceAPIService(client: client).setMarketingConsent(true)
        let body = try XCTUnwrap(client.lastBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["marketing"] as? Bool, true)
    }
}
