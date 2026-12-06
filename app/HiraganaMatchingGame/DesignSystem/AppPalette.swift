import SwiftUI

/// 16 進の値で持つ色。値はコントラスト比のテストに使い、`color` は画面で使う（#74）
struct PaletteColor: Equatable {
    let hex: UInt32

    var red: Double { Double((hex >> 16) & 0xFF) / 255 }
    var green: Double { Double((hex >> 8) & 0xFF) / 255 }
    var blue: Double { Double(hex & 0xFF) / 255 }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue)
    }
}

/// 新しい絵柄（B ポップ）の色。決まりは docs/design/design-system.md（#74）
/// sky の上に白い文字を置かない（コントラスト比 2.56）。白い文字のボタンは skyDeep を使う
enum AppPalette {
    /// 画面の背景の主役
    static let sky = PaletteColor(hex: 0x3FA9F5)
    /// カードの下地・広い背景
    static let skyLight = PaletteColor(hex: 0xE6F4FE)
    /// 白い文字を載せるボタン
    static let skyDeep = PaletteColor(hex: 0x1A6FC0)
    /// 「あ」カード・星・強調
    static let sunny = PaletteColor(hex: 0xFFD54A)
    /// 文字
    static let ink = PaletteColor(hex: 0x1E2A5A)
    /// 補助の文字（説明・まだ開いていない項目）。不透明度で薄めずにこの色を使う（#74 PR6）
    static let inkSoft = PaletteColor(hex: 0x5B6488)
    /// ほめる演出・正解のきらめき
    static let cheek = PaletteColor(hex: 0xFF8FA3)
    /// カード・吹き出し
    static let white = PaletteColor(hex: 0xFFFFFF)
    /// 正解
    static let success = PaletteColor(hex: 0x1E7F45)
    /// まちがい
    static let error = PaletteColor(hex: 0xC93545)
}
