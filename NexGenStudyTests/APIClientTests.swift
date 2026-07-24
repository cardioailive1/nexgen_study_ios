import XCTest
@testable import NexGenStudy

private struct Echo: Decodable, Equatable { let value: String }

final class APIClientTests: XCTestCase {

    private func makeResponse(_ request: URLRequest, _ status: Int) -> HTTPURLResponse {
        HTTPURLResponse(url: request.url!, statusCode: status,
                        httpVersion: "HTTP/1.1", headerFields: nil)!
    }

    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
    }

    func testDecodesSuccessfulResponse() async throws {
        StubURLProtocol.handler = { request in
            (self.makeResponse(request, 200), #"{"value":"ok"}"#.data(using: .utf8)!)
        }
        let client = APIClient(session: StubURLProtocol.session())
        let result = try await client.send(Endpoint(path: APIEndpoints.Users.me), as: Echo.self)
        XCTAssertEqual(result, Echo(value: "ok"))
    }

    func testAttachesBearerTokenWhenAvailable() async throws {
        StubURLProtocol.handler = { request in
            (self.makeResponse(request, 200), #"{"value":"ok"}"#.data(using: .utf8)!)
        }
        let client = APIClient(session: StubURLProtocol.session())
        client.accessTokenProvider = { "token-abc" }
        _ = try await client.send(Endpoint(path: APIEndpoints.Users.me), as: Echo.self)
        XCTAssertEqual(StubURLProtocol.requests.first?
            .value(forHTTPHeaderField: "Authorization"), "Bearer token-abc")
    }

    func testRefreshesOnceThenRetriesTheOriginalRequest() async throws {
        var meCallCount = 0
        StubURLProtocol.handler = { request in
            let path = request.url?.path ?? ""
            if path.hasSuffix("/api/auth/refresh") {
                return (self.makeResponse(request, 200),
                        #"{"accessToken":"fresh-token"}"#.data(using: .utf8)!)
            }
            meCallCount += 1
            if meCallCount == 1 {
                return (self.makeResponse(request, 401), Data())
            }
            return (self.makeResponse(request, 200), #"{"value":"ok"}"#.data(using: .utf8)!)
        }

        let client = APIClient(session: StubURLProtocol.session())
        var stored: String?
        client.accessTokenProvider = { stored ?? "stale-token" }
        client.accessTokenSink = { stored = $0 }

        let result = try await client.send(Endpoint(path: APIEndpoints.Users.me), as: Echo.self)
        XCTAssertEqual(result, Echo(value: "ok"))
        XCTAssertEqual(stored, "fresh-token")
        XCTAssertEqual(meCallCount, 2)
    }

    func testFailedRefreshSurfacesUnauthorizedAndSignalsExpiry() async {
        StubURLProtocol.handler = { request in
            (self.makeResponse(request, 401), Data())
        }
        let client = APIClient(session: StubURLProtocol.session())
        var expired = false
        client.onSessionExpired = { expired = true }

        do {
            _ = try await client.send(Endpoint(path: APIEndpoints.Users.me), as: Echo.self)
            XCTFail("expected unauthorized")
        } catch {
            XCTAssertEqual(error as? NetworkError, .unauthorized)
        }
        XCTAssertTrue(expired)
    }

    func testMapsStatusCodesToSpecificErrors() async {
        let cases: [(Int, String, NetworkError)] = [
            (403, #"{"error":"upgrade"}"#, .upgradeRequired("upgrade")),
            (429, #"{"error":"limit"}"#,   .rateLimited("limit")),
            (423, #"{"error":"locked"}"#,  .locked("locked")),
        ]
        for (status, json, expected) in cases {
            StubURLProtocol.handler = { request in
                (self.makeResponse(request, status), json.data(using: .utf8)!)
            }
            let client = APIClient(session: StubURLProtocol.session())
            do {
                _ = try await client.send(Endpoint(path: APIEndpoints.AI.generate), as: Echo.self)
                XCTFail("expected failure for status \(status)")
            } catch {
                XCTAssertEqual(error as? NetworkError, expected)
            }
        }
    }

    func testMapsValidatorErrorsToValidationCase() async {
        StubURLProtocol.handler = { request in
            let json = #"{"errors":[{"msg":"Invalid value","path":"email"}]}"#
            return (self.makeResponse(request, 400), json.data(using: .utf8)!)
        }
        let client = APIClient(session: StubURLProtocol.session())
        do {
            _ = try await client.send(Endpoint(path: APIEndpoints.Auth.register), as: Echo.self)
            XCTFail("expected validation failure")
        } catch {
            XCTAssertEqual(error as? NetworkError, .validation(["Invalid value"]))
        }
    }
}
