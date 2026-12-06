import SwiftUI

/// 終了画面（#74 PR5）。もっちー・見出し・星・結果と、「つぎの レベル」「もういちど」「もどる」のボタン。
/// 時間切れで終わったときも出す（#141）
struct GameEndView: View {
    let model: GameEndModel
    /// 横向きなど、縦の幅が狭いとき。もっちーを横に並べる
    let isCompact: Bool
    let onNextLevel: () -> Void
    let onRestart: () -> Void
    let onBack: () -> Void

    var body: some View {
        ViewThatFits(in: .vertical) {
            layout
            ScrollView {
                layout
            }
        }
    }

    @ViewBuilder
    private var layout: some View {
        if isCompact {
            HStack(alignment: .center, spacing: 16) {
                MocchiView(expression: model.expression, size: 80)
                card
            }
            .padding()
        } else {
            VStack(spacing: 16) {
                MocchiView(expression: model.expression, size: 120)
                card
            }
            .padding()
        }
    }

    private var card: some View {
        VStack(spacing: 16) {
            summary
            buttons
        }
        .padding(20)
        .frame(maxWidth: 480)
        // 影は形だけに付ける（中の文字に影を乗せない）
        .background {
            RoundedRectangle(cornerRadius: AppRadius.large)
                .fill(AppPalette.white.color)
                .appCardShadow()
        }
    }

    private var summary: some View {
        VStack(spacing: 8) {
            Text(model.headline)
                .font(AppFont.rounded(.title2))
                .foregroundStyle(AppPalette.ink.color)
                .multilineTextAlignment(.center)
            HStack(spacing: 6) {
                ForEach(0 ..< 3, id: \.self) { index in
                    Image(systemName: index < model.earnedStars ? "star.fill" : "star")
                        .font(AppFont.rounded(.title))
                        .foregroundStyle(
                            index < model.earnedStars ? AppPalette.sunny.color : AppPalette.ink.color.opacity(0.25)
                        )
                }
            }
            Text(model.resultText)
                .font(AppFont.rounded(.headline))
                .foregroundStyle(AppPalette.ink.color)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        // 見出し・星・結果は 1 つにまとめて読む
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.accessibilitySummary)
        // 外側の入れ物に付けると、中のボタンの識別子まで上書きされるので、まとめた要素に付ける
        .accessibilityIdentifier("game.end")
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            if model.nextLevel != nil {
                endButton(AccessibilityText.gameNextLevel, isPrimary: true, identifier: "game.end.next", action: onNextLevel)
            }
            endButton(AccessibilityText.gameRetry, isPrimary: false, identifier: "game.end.retry", action: onRestart)
            endButton(AccessibilityText.gameBack, isPrimary: false, identifier: "game.end.back", action: onBack)
        }
    }

    private func endButton(_ title: String, isPrimary: Bool, identifier: String, action: @escaping () -> Void) -> some View {
        Button {
            let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
            impactFeedback.impactOccurred()
            action()
        } label: {
            Text(title)
                .font(AppFont.rounded(.headline))
                .foregroundStyle(AppPalette.ink.color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(
                    isPrimary ? AppPalette.sunny.color : AppPalette.white.color,
                    in: RoundedRectangle(cornerRadius: AppRadius.medium)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadius.medium)
                        .stroke(AppPalette.ink.color.opacity(isPrimary ? 0 : 0.15), lineWidth: 2)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

#Preview {
    GameEndView(
        model: GameEndModel.make(
            level: 1,
            score: 4,
            totalQuestions: 5,
            earnedStars: 2,
            service: LevelProgressionService(forTesting: true)
        ),
        isCompact: false,
        onNextLevel: {},
        onRestart: {},
        onBack: {}
    )
    .background(AppPalette.skyLight.color)
}
