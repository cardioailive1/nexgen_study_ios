import XCTest
@testable import NexGenStudy

private final class MockAuthService: AuthAPIServicing {
    
    var loginOutcomes: [LoginOutcome] = []
    var loginError: Error?
    private(set) var loginCalls: [(email: String, password: String, mfaCode: String?)] = []
    var registeredUserId = "u9"

    func register(email: String, password: String, fullName: String) async throws -> String {
        registeredUserId
    }

    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome {
        loginCalls.append((email, password, mfaCode))
        if let loginError { throw loginError }
        return loginOutcomes.isEmpty ? .mfaRequired : loginOutcomes.removeFirst()
    }
    
    func signInWithApple(identityToken: String, nonce: String, fullName: String?, email: String?) async throws -> NexGenStudy.LoginOutcome { return loginOutcomes.removeFirst() }

    func logout() async throws {}
    func forgotPassword(email: String) async throws {}
    func resetPassword(token: String, password: String) async throws {}
    func mfaSetup() async throws -> MFASetupResponse {
        MFASetupResponse(secret: "S", otpauthUrl: "otpauth://x")
    }
    func mfaVerify(code: String) async throws -> [String] { ["a"] }
    func mfaDisable(code: String) async throws {}
}

private func makeUser(plan: Plan = .trial, mfa: Bool = false) -> UserEntity {
    UserEntity(id: "u1", email: "a@b.com", fullName: "Alex", plan: plan,
               mfaEnabled: mfa, emailVerified: nil, trialEndsAt: nil,
               dailyUsageCount: nil, totalGenerations: nil, subscriptionStatus: "Active")
}

@MainActor
final class AuthenticationManagerTests: XCTestCase {

    private var keychain: KeychainHelper!

    override func setUp() {
        super.setUp()
        keychain = KeychainHelper(service: "com.W9464NC4J7.nexgenstudy.tests.auth")
        keychain.delete(AppConstants.Keychain.accessToken)
    }

    override func tearDown() {
        keychain.delete(AppConstants.Keychain.accessToken)
        super.tearDown()
    }

    private func makeManager(_ service: MockAuthService) -> AuthenticationManager {
        AuthenticationManager(service: service, keychain: keychain, client: APIClient())
    }

    func testSuccessfulSignInStoresTokenAndAuthenticates() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.session(user: makeUser(), accessToken: "tok")]
        let manager = makeManager(service)

        try await manager.signIn(email: "a@b.com", password: "Passw0rd")

        XCTAssertEqual(manager.state, .authenticated(makeUser()))
        XCTAssertEqual(keychain.read(AppConstants.Keychain.accessToken), "tok")
    }

    func testMFAChallengeIsEnteredWithoutStoringAToken() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.mfaRequired]
        let manager = makeManager(service)

        try await manager.signIn(email: "a@b.com", password: "Passw0rd")

        XCTAssertEqual(manager.state, .mfaChallenge)
        XCTAssertNil(keychain.read(AppConstants.Keychain.accessToken))
    }

    func testSubmittingTheMFACodeReplaysTheOriginalCredentials() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.mfaRequired,
                                 .session(user: makeUser(mfa: true), accessToken: "tok")]
        let manager = makeManager(service)

        try await manager.signIn(email: "a@b.com", password: "Passw0rd")
        try await manager.submitMFACode("123456")

        XCTAssertEqual(service.loginCalls.count, 2)
        XCTAssertNil(service.loginCalls[0].mfaCode)
        XCTAssertEqual(service.loginCalls[1].mfaCode, "123456")
        XCTAssertEqual(service.loginCalls[1].password, "Passw0rd")
        XCTAssertEqual(manager.state, .authenticated(makeUser(mfa: true)))
    }

    func testCancellingTheChallengeClearsHeldCredentials() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.mfaRequired]
        let manager = makeManager(service)

        try await manager.signIn(email: "a@b.com", password: "Passw0rd")
        manager.cancelMFAChallenge()

        XCTAssertEqual(manager.state, .unauthenticated)

        do {
            try await manager.submitMFACode("123456")
            XCTFail("expected the challenge to be gone")
        } catch {
            XCTAssertEqual(error as? NetworkError, .unauthorized)
        }
    }

    func testFailedSignInReturnsToUnauthenticated() async {
        let service = MockAuthService()
        service.loginError = NetworkError.server(status: 401, message: "Invalid email or password.")
        let manager = makeManager(service)

        do {
            try await manager.signIn(email: "a@b.com", password: "wrong")
            XCTFail("expected failure")
        } catch {
            XCTAssertEqual(manager.state, .unauthenticated)
        }
    }

    func testSignUpThenSignsInAutomatically() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.session(user: makeUser(), accessToken: "tok")]
        let manager = makeManager(service)

        try await manager.signUp(email: "a@b.com", password: "Passw0rd", fullName: "Alex")

        XCTAssertEqual(manager.state, .authenticated(makeUser()))
        XCTAssertEqual(service.loginCalls.count, 1)
    }

    func testSignOutClearsTheStoredToken() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.session(user: makeUser(), accessToken: "tok")]
        let manager = makeManager(service)
        try await manager.signIn(email: "a@b.com", password: "Passw0rd")

        await manager.signOut()

        XCTAssertEqual(manager.state, .unauthenticated)
        XCTAssertNil(keychain.read(AppConstants.Keychain.accessToken))
    }
}
