import SwiftUI

struct FlashcardOutputView: View {
    @Binding var cards: [Flashcard]
    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var dragOffset: CGSize = .zero

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Label("Flashcards", systemImage: "bolt.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
                Spacer()
                Text("\(currentIndex + 1) / \(cards.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Card
            ZStack {
                ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                    if index == currentIndex {
                        FlashcardView(card: card, isFlipped: $isFlipped)
                            .offset(dragOffset)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        dragOffset = value.translation
                                    }
                                    .onEnded { value in
                                        if value.translation.width < -80 && currentIndex < cards.count - 1 {
                                            withAnimation(.spring()) {
                                                currentIndex += 1
                                                isFlipped = false
                                                dragOffset = .zero
                                            }
                                        } else if value.translation.width > 80 && currentIndex > 0 {
                                            withAnimation(.spring()) {
                                                currentIndex -= 1
                                                isFlipped = false
                                                dragOffset = .zero
                                            }
                                        } else {
                                            withAnimation(.spring()) { dragOffset = .zero }
                                        }
                                    }
                            )
                    }
                }
            }
            .frame(height: 200)

            // Tap hint
            Text("Tap card to reveal · Swipe to navigate")
                .font(.caption)
                .foregroundStyle(.tertiary)

            // Navigation dots
            HStack(spacing: 6) {
                ForEach(0..<min(cards.count, 10), id: \.self) { i in
                    Circle()
                        .fill(i == currentIndex ? Color.orange : Color.border)
                        .frame(width: 6, height: 6)
                }
                if cards.count > 10 {
                    Text("...")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            // Navigation buttons
            HStack(spacing: 12) {
                Button {
                    if currentIndex > 0 {
                        withAnimation(.spring()) {
                            currentIndex -= 1
                            isFlipped = false
                        }
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .disabled(currentIndex == 0)

                Button {
                    if currentIndex < cards.count - 1 {
                        withAnimation(.spring()) {
                            currentIndex += 1
                            isFlipped = false
                        }
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .disabled(currentIndex == cards.count - 1)
            }
        }
        .padding(14)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.orange.opacity(0.3), lineWidth: 1))
    }
}

struct FlashcardView: View {
    let card: Flashcard
    @Binding var isFlipped: Bool

    var body: some View {
        ZStack {
            // Front
            cardFace(text: card.question, label: "QUESTION", color: .accent)
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))

            // Back
            cardFace(text: card.answer, label: "ANSWER", color: .green)
                .opacity(isFlipped ? 1 : 0)
                .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
        }
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.4)) {
                isFlipped.toggle()
            }
        }
    }

    func cardFace(text: String, label: String, color: Color) -> some View {
        VStack(spacing: 12) {
            Text(label)
                .font(.caption2.bold())
                .foregroundStyle(color)
                .tracking(2)

            Spacer()

            Text(text)
                .font(.subheadline.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)

            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.background)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(color.opacity(0.3), lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
    }
}
