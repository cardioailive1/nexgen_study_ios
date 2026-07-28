import Foundation

class StorageService {
    static let shared = StorageService()
    private let key = "nexgen_saved_outputs"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func save(_ output: SavedOutput) {
        var all = loadAll()
        all.insert(output, at: 0)
        if all.count > 100 { all = Array(all.prefix(100)) }
        if let data = try? encoder.encode(all) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func loadAll() -> [SavedOutput] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let outputs = try? decoder.decode([SavedOutput].self, from: data)
        else { return [] }
        return outputs
    }

    func delete(id: String) {
        var all = loadAll()
        all.removeAll { $0.id == id }
        if let data = try? encoder.encode(all) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func deleteAll() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
