import Foundation

struct AppleVerifyRequest: Encodable {
    /// The signed JWS transaction. Named `receiptData` because that is the field
    /// the backend reads; it rejects the request with "Receipt data is required."
    /// under any other key.
    let receiptData: String
    let productId: String
}

/// Posts a verified App Store transaction to the backend, which sets the plan.
protocol SubscriptionServicing {
    func verify(signedTransaction: String, productID: String) async throws
}

final class SubscriptionAPIService: SubscriptionServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func verify(signedTransaction: String, productID: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Subscriptions.appleVerify, .post,
            body: AppleVerifyRequest(receiptData: signedTransaction, productId: productID)
        )
        try await client.send(endpoint)
    }
}
