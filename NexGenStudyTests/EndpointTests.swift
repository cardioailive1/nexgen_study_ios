import XCTest
@testable import NexGenStudy

final class EndpointTests: XCTestCase {
    func testURLRequestResolvesAgainstBaseURL() throws {
        let endpoint = Endpoint(path: APIEndpoints.Auth.login, method: .post)
        let request = try endpoint.urlRequest()
        XCTAssertEqual(request.url?.absoluteString,
                       AppConfig.baseURL.absoluteString + "/api/auth/login")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
    }

    func testJSONFactoryEncodesBody() throws {
        struct Payload: Encodable { let email: String }
        let endpoint = try Endpoint.json(APIEndpoints.Auth.login, .post,
                                         body: Payload(email: "a@b.com"))
        let request = try endpoint.urlRequest()
        let decoded = try XCTUnwrap(request.httpBody)
        let text = String(data: decoded, encoding: .utf8)
        XCTAssertEqual(text, #"{"email":"a@b.com"}"#)
    }

    func testCustomHeadersAreApplied() throws {
        var endpoint = Endpoint(path: APIEndpoints.Users.me)
        endpoint.headers["Authorization"] = "Bearer abc"
        let request = try endpoint.urlRequest()
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer abc")
    }
}
