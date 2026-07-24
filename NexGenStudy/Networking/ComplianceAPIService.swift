import Foundation

/// Calls against the `/api/compliance` router.
protocol ComplianceServicing {
    func privacyNotice() async throws -> PrivacyNotice
    func exportData() async throws -> Data
    func deleteAccount() async throws
    func setMarketingConsent(_ marketing: Bool) async throws
}

final class ComplianceAPIService: ComplianceServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func privacyNotice() async throws -> PrivacyNotice {
        try await client.send(Endpoint(path: APIEndpoints.Compliance.privacyNotice), as: PrivacyNotice.self)
    }

    func exportData() async throws -> Data {
        try await client.sendForData(Endpoint(path: APIEndpoints.Compliance.dataExport, method: .post))
    }

    func deleteAccount() async throws {
        try await client.send(Endpoint(path: APIEndpoints.Compliance.deleteAccount, method: .post))
    }

    func setMarketingConsent(_ marketing: Bool) async throws {
        struct Body: Encodable { let marketing: Bool }
        let endpoint = try Endpoint.json(APIEndpoints.Compliance.consent, .put, body: Body(marketing: marketing))
        try await client.send(endpoint)
    }
}
