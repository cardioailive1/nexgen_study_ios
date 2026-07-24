import Foundation

/// Data model for the bundled tool catalog. See Resources/ToolCatalog.json.
enum FieldType: String, Codable {
    case text, textarea, select, upload
}

struct Field: Codable, Identifiable, Equatable {
    let id: String
    let label: String
    let type: FieldType
    let placeholder: String?
    let options: [String]?
    let rows: Int?
    let optional: Bool

    private enum CodingKeys: String, CodingKey {
        case id, label, type, placeholder, options, rows, optional
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id          = try c.decode(String.self, forKey: .id)
        label       = try c.decode(String.self, forKey: .label)
        type        = try c.decode(FieldType.self, forKey: .type)
        placeholder = try c.decodeIfPresent(String.self, forKey: .placeholder)
        options     = try c.decodeIfPresent([String].self, forKey: .options)
        rows        = try c.decodeIfPresent(Int.self, forKey: .rows)
        optional    = try c.decodeIfPresent(Bool.self, forKey: .optional) ?? false
    }
}

struct SubTool: Codable, Identifiable, Equatable {
    let id: String
    let label: String
    let icon: String
    let fields: [Field]
    let system: String
    let promptTemplate: String
}

struct Tool: Codable, Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let requiredPlan: Plan?
    let subs: [SubTool]
}

struct ToolCatalog: Codable, Equatable {
    let tools: [Tool]
}

// Navigation identity is by id; the synthesised `Equatable` above stays for tests.
extension Tool: Hashable {
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension SubTool: Hashable {
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
