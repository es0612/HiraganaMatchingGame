import SwiftUI

/// 見守り役のキャラ「もっちー」の表情（#74）。画像の作り直し方は docs/design/design-system.md の 5 章
enum MocchiExpression: String, CaseIterable {
    /// ふつう
    case normal
    /// にっこり（正解）
    case happy
    /// おうえん（まちがい・はげまし）
    case cheer
    /// かんがえる（ヒント）
    case think

    var assetName: String {
        "Mocchi" + rawValue.prefix(1).uppercased() + rawValue.dropFirst()
    }
}

/// 表情以外の、もっちーとアイコンの絵（#74）
enum MocchiArt {
    /// 「あ」カードを持つ姿（アイコンの絵から抜いたもの）。起動画面で使う
    static let holdingCard = "MocchiHoldingCard"
    /// アプリのアイコンと同じ絵（「アプリについて」の表示用）
    static let appIcon = "AppIconArtwork"
}

/// もっちーの表情を、size × size の枠に収めて出す。飾りなので読み上げない（#74）
struct MocchiView: View {
    let expression: MocchiExpression
    let size: CGFloat

    init(expression: MocchiExpression, size: CGFloat) {
        self.expression = expression
        self.size = size
    }

    var body: some View {
        Image(expression.assetName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        ForEach(MocchiExpression.allCases, id: \.self) { expression in
            MocchiView(expression: expression, size: 80)
        }
    }
    .padding()
    .background(AppPalette.skyLight.color)
}
