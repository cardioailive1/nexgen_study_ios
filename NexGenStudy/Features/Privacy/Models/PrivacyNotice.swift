import Foundation

/// The privacy disclosure served by `/api/compliance/privacy-notice`.
struct PrivacyNotice: Decodable, Equatable {
    let dataController: String
    let contact: String
    let governingLaw: String
    let lastUpdated: String
    let standards: [String]
    let rights: [String]
    let thirdParties: [ThirdParty]

    struct ThirdParty: Decodable, Equatable, Identifiable {
        let name: String
        let purpose: String
        let dataShared: String
        let policyUrl: String
        var id: String { name }
    }
}
