import SwiftUI

/// 角丸は大・中・小の 3 段階にそろえる（#74）
enum AppRadius {
    /// 画面の大きなカード・シート
    static let large: CGFloat = 28
    /// 選択肢のカード・ボタン
    static let medium: CGFloat = 18
    /// 小さなバッジ・タグ
    static let small: CGFloat = 12
}

extension View {
    /// 影は 1 種類だけ。下方向の、ぼかしの少ない影（フラットな絵柄に合わせる。#74）
    func appCardShadow() -> some View {
        appCardShadow(isVisible: true)
    }
    
    /// 状態で影を付けたり消したりするとき（まだ開いていないカードは影なし。#74 PR6）
    func appCardShadow(isVisible: Bool) -> some View {
        shadow(color: AppPalette.ink.color.opacity(isVisible ? 0.18 : 0), radius: 2, x: 0, y: 4)
    }
}
