import Foundation

/// Persists saved outputs in UserDefaults: newest-first, capped at 100.
final class SavedOutputStore {
    // ponytail: UserDefaults list, hard cap 100. Move to a file or Core Data
    // only if saved outputs grow large or need querying.
    private let defaults: UserDefaults
    private let key: String
    private let cap = 100

    private let encoder: JSONEncoder = {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }()

    init(defaults: UserDefaults = .standard, key: String = "nexgen_saved_outputs") {
        self.defaults = defaults
        self.key = key
    }

    func save(_ result: GenerationResult) {
        var items = all()
        items.insert(SavedOutput(result: result), at: 0)
        if items.count > cap { items = Array(items.prefix(cap)) }
        persist(items)
    }

    func all() -> [SavedOutput] {
        guard let data = defaults.data(forKey: key),
              let items = try? decoder.decode([SavedOutput].self, from: data) else {
            return []
        }
        return items
    }

    func delete(id: UUID) {
        persist(all().filter { $0.id != id })
    }

    func deleteAll() {
        defaults.removeObject(forKey: key)
    }

    private func persist(_ items: [SavedOutput]) {
        if let data = try? encoder.encode(items) {
            defaults.set(data, forKey: key)
        }
    }
}
