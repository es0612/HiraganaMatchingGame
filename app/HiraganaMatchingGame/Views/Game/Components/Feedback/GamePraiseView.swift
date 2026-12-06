import SwiftUI

/// 正解したときに、問題の代わりに出すほめる画面（#74 PR5。もっちーがにっこり）
struct GamePraiseView: View {
    /// 横向きなど、縦の幅が狭いとき。もっちーを小さくする
    let isCompact: Bool

    var body: some View {
        VStack(spacing: 12) {
            MocchiView(expression: .happy, size: isCompact ? 80 : 120)
            Text(AccessibilityText.gamePraise)
                .font(AppFont.rounded(.title))
                .foregroundStyle(AppPalette.ink.color)
                .accessibilityIdentifier("game.praise")
        }
        // 縦の真ん中に置く。正解の粒は画面の上のほう（ParticleEffectView の出口）から出るので、もっちーの顔に重ならない
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 20)
    }
}

#Preview {
    GamePraiseView(isCompact: false)
        .background(AppPalette.skyLight.color)
}
