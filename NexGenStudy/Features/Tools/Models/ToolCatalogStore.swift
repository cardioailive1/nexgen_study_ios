import Foundation

/// Loads the bundled tool catalog once and answers lookups against it.
final class ToolCatalogStore {
    let tools: [Tool]

    init(bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: "ToolCatalog", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            fatalError("ToolCatalog.json is missing from the app bundle.")
        }
        do {
            tools = try JSONDecoder().decode(ToolCatalog.self, from: data).tools
        } catch {
            fatalError("ToolCatalog.json failed to decode: \(error)")
        }
    }

    func tool(id: String) -> Tool? {
        tools.first { $0.id == id }
    }

    func subTool(tool: String, sub: String) -> (Tool, SubTool)? {
        guard let t = self.tool(id: tool), let s = t.subs.first(where: { $0.id == sub }) else { return nil }
        return (t, s)
    }
}
