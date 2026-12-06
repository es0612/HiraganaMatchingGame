import SwiftUI

struct AnswerChoicesView: View {
    let answerChoices: [HiraganaItem]
    let showFeedback: Bool
    let isProcessingAnswer: Bool
    let currentHiragana: String
    let isLandscape: Bool
    var scale: GameLayoutScale = .regular
    /// 間違えたときに正解を見せている間は true（#82）
    var isRevealingAnswer: Bool = false
    var revealedAnswer: String?
    var selectedAnswer: String?
    let onAnswerSelected: (String) -> Void
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass
    
    private var choiceButtonSize: CGFloat {
        isLandscape ? min(90, scale.choiceSize) : scale.choiceSize
    }
    
    var body: some View {
        // 説明文は 1 つだけにした（PO 判断 2026-11-01、#80）。#74 PR5 からは、もっちーの吹き出し（MocchiBubbleRow）
        VStack(spacing: 15) {
            if isLandscape {
                HStack(spacing: 20) {
                    ForEach(answerChoices, id: \.id) { choice in
                        markedChoiceButton(choice)
                    }
                }
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 20), count: 2), spacing: scale.spacing) {
                    ForEach(answerChoices, id: \.id) { choice in
                        markedChoiceButton(choice)
                    }
                }
            }
        }
    }
    
    private func answerChoiceButton(_ choice: HiraganaItem) -> some View {
        Button {
            // タップ時のハプティクスフィードバック
            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
            impactFeedback.impactOccurred()
            
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                onAnswerSelected(choice.imageName)
            }
        } label: {
            choiceCard(choice)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(showFeedback || isProcessingAnswer)
        .opacity(choiceOpacity(for: choice))
        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(Double.random(in: 0 ... 0.3)), value: currentHiragana)
    }
    
    /// 選択肢 1 枚の見た目（#74 PR5。白いカードに絵文字、下に単語）
    private func choiceCard(_ choice: HiraganaItem) -> some View {
        VStack(spacing: 10) {
            Text(getEmojiForImageName(choice.imageName))
                .font(.system(size: choiceButtonSize * 0.55))
                .frame(width: choiceButtonSize, height: choiceButtonSize)
                // 影は形だけに付ける（中の文字に影を乗せない）
                .background {
                    RoundedRectangle(cornerRadius: AppRadius.medium)
                        .fill(AppPalette.white.color)
                        .appCardShadow()
                }
                .scaleEffect(showFeedback ? 1.2 : 1.0)
                .animation(.spring(response: 0.4, dampingFraction: 0.6), value: showFeedback)
            
            Text(getReadingForImageName(choice.imageName))
                .font(AppFont.rounded(.caption))
                .foregroundStyle(AppPalette.ink.color)
                .multilineTextAlignment(.center)
        }
    }
    
    // MARK: - 間違えたときの印（#82）
    
    private func markedChoiceButton(_ choice: HiraganaItem) -> some View {
        answerChoiceButton(choice)
            .overlay { markOverlay(for: choice) }
            .accessibilityLabel(AccessibilityText.answerChoice(reading: getReadingForImageName(choice.imageName), mark: mark(for: choice)))
    }
    
    private func mark(for choice: HiraganaItem) -> AnswerChoiceMark {
        AnswerChoiceMark.mark(
            for: choice.imageName,
            isRevealing: isRevealingAnswer,
            revealedAnswer: revealedAnswer,
            selectedAnswer: selectedAnswer
        )
    }
    
    private func choiceOpacity(for choice: HiraganaItem) -> Double {
        switch mark(for: choice) {
        case .correct, .wrongSelection:
            1.0
        case .dimmed:
            0.3
        case .none:
            (showFeedback || isProcessingAnswer) ? 0.5 : 1.0
        }
    }
    
    @ViewBuilder
    private func markOverlay(for choice: HiraganaItem) -> some View {
        switch mark(for: choice) {
        case .correct:
            RoundedRectangle(cornerRadius: AppRadius.medium + 6)
                .stroke(AppPalette.success.color, lineWidth: 5)
                .padding(-6)
                .overlay(alignment: .topTrailing) { markBadge(systemName: "circle", color: AppPalette.success.color) }
        case .wrongSelection:
            markBadge(systemName: "xmark", color: AppPalette.error.color)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        case .none, .dimmed:
            EmptyView()
        }
    }
    
    private func markBadge(systemName: String, color: Color) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 22, weight: .heavy))
            .foregroundStyle(color)
            .padding(6)
            .background(AppPalette.white.color, in: Circle())
            .offset(x: 10, y: -10)
            .accessibilityHidden(true)
    }
    
    // MARK: - Helper Functions
    
    private func getEmojiForImageName(_ imageName: String) -> String {
        HiraganaDataManager.shared.getEmojiForImageName(imageName)
    }
    
    private func getReadingForImageName(_ imageName: String) -> String {
        HiraganaDataManager.shared.getJapaneseWord(for: imageName) ?? imageName
    }
}

#Preview {
    let sampleChoices = [
        HiraganaItem(character: "あ", imageName: "ant", category: "animals"),
        HiraganaItem(character: "い", imageName: "dog", category: "animals"),
        HiraganaItem(character: "う", imageName: "rabbit", category: "animals"),
        HiraganaItem(character: "え", imageName: "shrimp", category: "animals")
    ]
    
    AnswerChoicesView(
        answerChoices: sampleChoices,
        showFeedback: false,
        isProcessingAnswer: false,
        currentHiragana: "あ",
        isLandscape: false
    ) { selectedAnswer in
        print("Selected: \(selectedAnswer)")
    }
    .padding()
}
