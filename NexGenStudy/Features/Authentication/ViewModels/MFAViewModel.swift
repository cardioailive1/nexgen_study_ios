import Foundation

@MainActor
final class MFAViewModel: ObservableObject {
    @Published var code = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSubmitting = false

    var canSubmit: Bool {
        code.count == 6
            && code.allSatisfy(\.isNumber)
            && !isSubmitting
    }

    func submit(using manager: AuthenticationManager) async {
        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await manager.submitMFACode(code)
        } catch {
            code = ""
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "That code wasn't accepted. Please try again."
        }
    }
}
