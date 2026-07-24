import Foundation

@MainActor
final class UsageViewModel: ObservableObject {
    @Published private(set) var snapshot: UsageSnapshot?

    private let service: AIServicing

    init(service: AIServicing = AIAPIService()) {
        self.service = service
    }

    func refresh() async {
        snapshot = try? await service.usage()
    }
}
