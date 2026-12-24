import SwiftUI

/// A flashcard deck built from the `flash` tool's JSON: tap to flip, swipe or
/// use the buttons to move, with a progress bar along the bottom.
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
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("Flashcards")
        .navigationBarTitleDisplayMode(.inline)
        .brandNavigationBar()
    }

    private var deck: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Eyebrow(text: "\(cards.count) cards · saved to History", color: AppColor.accent)

            FlashcardFace(card: cards[index], position: "\(index + 1) / \(cards.count)", flipped: $flipped)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 320)
                .offset(drag)
                .gesture(
                    DragGesture()
                        .onChanged { drag = $0.translation }
                        .onEnded(handleDragEnd)
                )

            progress

            HStack(spacing: 10) {
                OutlineButton(title: "Still learning", systemImage: "arrow.uturn.backward") { step(-1) }
                    .disabled(index == 0)
                    .opacity(index == 0 ? 0.5 : 1)
                PrimaryButton(title: "Got it", isEnabled: index < cards.count - 1) { step(1) }
            }

            Spacer(minLength: 0)
        }
        .padding(Spacing.lg)
    }

    private var progress: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(AppColor.surface)
                Capsule()
                    .fill(AppColor.cyan)
                    .frame(width: geo.size.width * CGFloat(index + 1) / CGFloat(max(cards.count, 1)))
                    .shadow(color: AppColor.cyan.opacity(0.6), radius: 6)
            }
        }
        .frame(height: 6)
        .accessibilityElement()
        .accessibilityLabel("Card \(index + 1) of \(cards.count)")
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
    let position: String
    @Binding var flipped: Bool

    var body: some View {
        ZStack {
            face(card.question, label: "Question", hint: "Tap the card to see the answer")
                .opacity(flipped ? 0 : 1)
                .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            face(card.answer, label: "Answer", hint: "Tap to see the question")
                .opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(flipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.4)) { flipped.toggle() }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Flips the card")
    }

    private func face(_ text: String, label: String, hint: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Eyebrow(text: label, color: AppColor.accent)
                Spacer()
                Eyebrow(text: position, color: AppColor.muted)
            }
            Text(text)
                .font(.system(size: 24, weight: .heavy))
                .foregroundStyle(AppColor.text)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Label(hint, systemImage: "arrow.triangle.2.circlepath")
                .font(.system(size: 13))
                .foregroundStyle(AppColor.muted)
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(AppColor.borderStrong, lineWidth: 1)
        )
        .shadow(color: AppColor.cyan.opacity(0.1), radius: 20)
    }
}
