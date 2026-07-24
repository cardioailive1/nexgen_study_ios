import Foundation

struct AppleVerifyRequest: Encodable {
    let signedTransaction: String
}

/// Posts a verified App Store transaction to the backend, which sets the plan.
protocol SubscriptionServicing {
    func verify(signedTransaction: String) async throws
}

final class SubscriptionAPIService: SubscriptionServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func verify(signedTransaction: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Subscriptions.appleVerify, .post,
            body: AppleVerifyRequest(signedTransaction: signedTransaction)
        )
        try await client.send(endpoint)
    }
}
