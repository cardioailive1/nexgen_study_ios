import Foundation

/// One flashcard from the `flash` tool.
struct Flashcard: Identifiable, Equatable {
    let id = UUID()
    let question: String
    let answer: String
}

/// Parses the `flash` tool's JSON payload into cards.
enum FlashcardDeck {
    private struct Payload: Decodable {
        struct Card: Decodable { let q: String; let a: String }
        let cards: [Card]
    }

    static func parse(_ raw: String) -> [Flashcard] {
        guard let json = JSONExtractor.firstObject(in: raw),
              let data = json.data(using: .utf8),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            return []
        }
        return payload.cards.map { Flashcard(question: $0.q, answer: $0.a) }
    }
}

/// Recovers the first balanced `{ … }` object from a string that may be wrapped
/// in a code fence or preceded by prose.
enum JSONExtractor {
    static func firstObject(in raw: String) -> String? {
        guard let start = raw.firstIndex(of: "{") else { return nil }
        var depth = 0
        var index = start
        while index < raw.endIndex {
            let ch = raw[index]
            if ch == "{" { depth += 1 }
            else if ch == "}" {
                depth -= 1
                if depth == 0 { return String(raw[start...index]) }
            }
            index = raw.index(after: index)
        }
        return nil
    }
}
