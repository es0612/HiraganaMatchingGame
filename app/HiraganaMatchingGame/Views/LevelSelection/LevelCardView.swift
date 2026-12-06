import SwiftUI

/// ホームのレベルのカード 1 枚（#74 PR4）。
/// 真ん中に行の 1 文字目を大きく出し、ロック中でも何の文字が開くかと、あと何こで開くかが分かるようにする
struct LevelCardView: View {
    let card: LevelCardModel
    /// 横向きなど、縦の幅が狭いとき。大きな文字を少し小さくする
    let isCompact: Bool
    let onTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPulsing = false

    var body: some View {
        Button(action: tap) {
            content
        }
        .buttonStyle(.plain)
        // .disabled にするとカード全体が薄くなり、行の文字や「あと N」が読みにくくなる。
        // 押せないことは tap() の中で止め、読み上げは「ロック中」で伝える
        .accessibilityLabel(card.accessibilityLabel)
        .accessibilityIdentifier("home.level.\(card.level)")
        .onAppear(perform: startPulse)
    }

    private var content: some View {
        VStack(spacing: 4) {
            Text(card.headline)
                .font(AppFont.rounded(isCompact ? .title : .largeTitle))
                .foregroundStyle(AppPalette.ink.color)
                .opacity(card.isUnlocked ? 1 : 0.5)
            Text(card.rowCharacters)
                .font(AppFont.rounded(.caption))
                .foregroundStyle(AppPalette.ink.color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("レベル \(card.level)")
                .font(AppFont.rounded(.caption2))
                .foregroundStyle(AppPalette.ink.color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            status
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .background(
            card.isUnlocked ? AppPalette.white.color : AppPalette.skyLight.color,
            in: RoundedRectangle(cornerRadius: AppRadius.medium)
        )
        .overlay {
            if card.isRecommended {
                RoundedRectangle(cornerRadius: AppRadius.medium)
                    .stroke(AppPalette.sunny.color, lineWidth: 3)
                    .scaleEffect(isPulsing ? 1.05 : 1.0)
            }
        }
        .appCardShadow()
    }

    @ViewBuilder
    private var status: some View {
        if let starsNeeded = card.starsNeeded {
            HStack(spacing: 2) {
                Image(systemName: "lock.fill")
                Text("★ あと \(starsNeeded)")
            }
            .font(AppFont.rounded(.caption))
            .foregroundStyle(AppPalette.ink.color)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        } else {
            HStack(spacing: 2) {
                ForEach(0 ..< 3, id: \.self) { index in
                    Image(systemName: index < card.stars ? "star.fill" : "star")
                        .font(AppFont.rounded(.caption))
                        .foregroundStyle(
                            index < card.stars ? AppPalette.sunny.color : AppPalette.ink.color.opacity(0.25)
                        )
                }
            }
            if card.isRecommended {
                Text(AccessibilityText.homeRecommended)
                    .font(AppFont.rounded(.caption2))
                    .foregroundStyle(AppPalette.ink.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(AppPalette.sunny.color, in: Capsule())
            }
        }
    }

    private func tap() {
        guard card.isUnlocked else { return }
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            onTap()
        }
    }

    /// おすすめの枠の点滅。「視差効果を減らす」がオンなら止める (#34)
    private func startPulse() {
        guard card.isRecommended, !reduceMotion else { return }
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
            isPulsing = true
        }
    }
}
