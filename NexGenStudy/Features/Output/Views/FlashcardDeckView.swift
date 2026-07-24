import SwiftUI

/// A swipeable, tappable flashcard deck built from the `flash` tool's JSON.
struct FlashcardDeckView: View {
    private let cards: [Flashcard]
    private let rawJSON: String

    @State private var index = 0
    @State private var flipped = false
    @State private var drag: CGSize = .zero

    init(rawJSON: String) {
        self.rawJSON = rawJSON
        self.cards = FlashcardDeck.parse(rawJSON)
    }

    var body: some View {
        Group {
            if cards.isEmpty {
                ScrollView { MarkdownView(text: rawJSON).padding(Spacing.lg) }
            } else {
                deck
            }
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Flashcards")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var deck: some View {
        VStack(spacing: Spacing.xl) {
            Text("\(index + 1) / \(cards.count)")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)

            ZStack {
                FlashcardFace(card: cards[index], flipped: $flipped)
                    .offset(drag)
                    .gesture(
                        DragGesture()
                            .onChanged { drag = $0.translation }
                            .onEnded(handleDragEnd)
                    )
            }
            .frame(height: 260)

            Text("Tap to reveal · swipe to move")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)

            HStack(spacing: Spacing.md) {
                navButton("chevron.left", enabled: index > 0) { step(-1) }
                navButton("chevron.right", enabled: index < cards.count - 1) { step(1) }
            }
        }
        .padding(Spacing.lg)
    }

    private func navButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.md)
                .background(AppColor.surface)
                .foregroundStyle(enabled ? AppColor.accent : AppColor.muted)
                .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        }
        .disabled(!enabled)
    }

    private func handleDragEnd(_ value: DragGesture.Value) {
        if value.translation.width < -80 { step(1) }
        else if value.translation.width > 80 { step(-1) }
        else { withAnimation(.spring()) { drag = .zero } }
    }

    private func step(_ delta: Int) {
        let next = index + delta
        guard next >= 0, next < cards.count else {
            withAnimation(.spring()) { drag = .zero }
            return
        }
        withAnimation(.spring()) {
            index = next
            flipped = false
            drag = .zero
        }
    }
}

/// A single card with a 3D flip between question and answer.
private struct FlashcardFace: View {
    let card: Flashcard
    @Binding var flipped: Bool

    var body: some View {
        ZStack {
            face(card.question, label: "QUESTION", color: AppColor.accent)
                .opacity(flipped ? 0 : 1)
                .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            face(card.answer, label: "ANSWER", color: AppColor.success)
                .opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(flipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
        }
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.4)) { flipped.toggle() }
        }
    }

    private func face(_ text: String, label: String, color: Color) -> some View {
        VStack(spacing: Spacing.md) {
            Text(label)
                .font(AppFont.caption())
                .foregroundStyle(color)
            Spacer()
            Text(text)
                .font(AppFont.headline())
                .multilineTextAlignment(.center)
                .foregroundStyle(AppColor.text)
            Spacer()
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(color.opacity(0.3), lineWidth: 1.5))
    }
}
