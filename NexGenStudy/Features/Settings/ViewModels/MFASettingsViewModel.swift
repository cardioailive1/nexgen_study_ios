import Foundation

@MainActor
final class MFASettingsViewModel: ObservableObject {
    enum Stage: Equatable { case idle, enrolling, showingBackupCodes }

    @Published private(set) var stage: Stage = .idle
    @Published private(set) var secret = ""
    @Published private(set) var otpauthURL = ""
    @Published private(set) var backupCodes: [String] = []
    @Published var code = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var isBusy = false

    private let service: AuthAPIServicing

    init(service: AuthAPIServicing = AuthAPIService()) {
        self.service = service
    }

    func beginEnrolment() async {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        do {
            let response = try await service.mfaSetup()
            secret = response.secret
            otpauthURL = response.otpauthUrl
            stage = .enrolling
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn't start MFA setup."
        }
    }

    func confirmEnrolment() async {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        do {
            backupCodes = try await service.mfaVerify(code: code)
            stage = .showingBackupCodes
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "That code wasn't accepted."
        }
    }

    @discardableResult
    func disable() async -> Bool {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        do {
            try await service.mfaDisable(code: code)
            stage = .idle
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn't disable MFA."
            return false
        }
    }
}
