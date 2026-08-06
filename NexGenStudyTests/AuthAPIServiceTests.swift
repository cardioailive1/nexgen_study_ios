import XCTest
@testable import NexGenStudy

/// Records the endpoints it is asked for and replays canned JSON.
private final class MockAPIClient: APIClientProtocol {
    var responses: [String: String] = [:]
    var error: Error?
    private(set) var sentEndpoints: [Endpoint] = []

    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        sentEndpoints.append(endpoint)
        if let error { throw error }
        guard let json = responses[endpoint.path],
              let data = json.data(using: .utf8) else {
            throw NetworkError.decoding
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }

    func send(_ endpoint: Endpoint) async throws {
        sentEndpoints.append(endpoint)
        if let error { throw error }
    }

    func sendForData(_ endpoint: Endpoint) async throws -> Data {
        sentEndpoints.append(endpoint)
        if let error { throw error }
        return Data()
    }
}

final class AuthAPIServiceTests: XCTestCase {

    func testLoginReturnsSessionWhenTokenPresent() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.login] = """
        {"user":{"id":"u1","email":"a@b.com","fullName":"Alex","plan":"TRIAL",
        "mfaEnabled":false},"accessToken":"tok"}
        """
        let service = AuthAPIService(client: client)
        let outcome = try await service.login(email: "a@b.com", password: "Passw0rd", mfaCode: nil)
        XCTAssertEqual(outcome, .session(
            user: UserEntity(id: "u1", email: "a@b.com", fullName: "Alex", plan: .trial,
                             mfaEnabled: false, emailVerified: nil, trialEndsAt: nil,
                             dailyUsageCount: nil, totalGenerations: nil, subscriptionStatus: "Active"),
            accessToken: "tok"))
    }

    func testLoginReturnsMFARequiredWhenServerAsksForACode() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.login] = #"{"requiresMfa":true}"#
        let service = AuthAPIService(client: client)
        let outcome = try await service.login(email: "a@b.com", password: "Passw0rd", mfaCode: nil)
        XCTAssertEqual(outcome, .mfaRequired)
    }

    func testLoginSendsMFACodeWhenProvided() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.login] = """
        {"user":{"id":"u1","email":"a@b.com","fullName":"Alex","plan":"TRIAL",
        "mfaEnabled":true},"accessToken":"tok"}
        """
        let service = AuthAPIService(client: client)
        _ = try await service.login(email: "a@b.com", password: "Passw0rd", mfaCode: "123456")

        let body = try XCTUnwrap(client.sentEndpoints.first?.body)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["mfaCode"] as? String, "123456")
    }

    func testLoginOmitsMFACodeKeyWhenNil() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.login] = #"{"requiresMfa":true}"#
        let service = AuthAPIService(client: client)
        _ = try await service.login(email: "a@b.com", password: "Passw0rd", mfaCode: nil)

        let body = try XCTUnwrap(client.sentEndpoints.first?.body)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertNil(json["mfaCode"])
    }

    func testRegisterPostsTermsAcceptedAndReturnsUserId() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.register] = #"{"userId":"u9"}"#
        let service = AuthAPIService(client: client)
        let id = try await service.register(email: "a@b.com", password: "Passw0rd", fullName: "Alex")
        XCTAssertEqual(id, "u9")

        let body = try XCTUnwrap(client.sentEndpoints.first?.body)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["termsAccepted"] as? String, "true")
    }

    func testMFAVerifyReturnsBackupCodes() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.mfaVerify] = #"{"backupCodes":["aaa","bbb"]}"#
        let service = AuthAPIService(client: client)
        let codes = try await service.mfaVerify(code: "123456")
        XCTAssertEqual(codes, ["aaa", "bbb"])
    }
}
