import SwiftUI

/// ゲーム中のもっちーと吹き出し（#74 PR5）。出題の文・まちがいのはげましを、チュートリアルと同じ話し方で出す
struct MocchiBubbleRow: View {
    let line: GameMocchiLine
    /// 横向きなど、縦の幅が狭いとき。もっちーを小さくする
    let isCompact: Bool

    var body: some View {
        HStack(spacing: 8) {
            MocchiView(expression: line.expression, size: isCompact ? 48 : 72)
            Text(line.text)
                .font(AppFont.rounded(.title3))
                .foregroundStyle(AppPalette.ink.color)
                // 単語の途中で折り返さないよう 1 行に収め、入りきらないときだけ小さくする
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                // 影は形だけに付ける（中の文字に影を乗せない）
                .background {
                    RoundedRectangle(cornerRadius: AppRadius.medium)
                        .fill(AppPalette.white.color)
                        .appCardShadow()
                }
                .accessibilityIdentifier("game.bubble")
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    VStack(spacing: 20) {
        MocchiBubbleRow(line: GameMocchiLine(expression: .normal, text: AccessibilityText.gameQuestion("か")), isCompact: false)
        MocchiBubbleRow(line: GameMocchiLine(expression: .cheer, text: AccessibilityText.gameReveal), isCompact: true)
    }
    .padding()
    .background(AppPalette.skyLight.color)
}
