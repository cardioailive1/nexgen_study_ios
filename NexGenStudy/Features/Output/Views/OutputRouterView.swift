import SwiftUI

/// Chooses the right presentation for a finished generation: the flashcard deck
/// for the `flash` tool, the markdown output view for everything else.
struct OutputRouterView: View {
    let result: GenerationResult
    var readOnly: Bool = false

    var body: some View {
        if result.tool == "flash" {
            FlashcardDeckView(rawJSON: result.body)
        } else {
            OutputView(result: result, readOnly: readOnly)
        }
    }
}
