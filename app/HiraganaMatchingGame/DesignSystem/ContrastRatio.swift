import Foundation

/// 文字と背景のコントラスト比（WCAG 2.x の相対輝度による。1.0〜21.0）（#74）
enum ContrastRatio {
    /// ふつうの文字の基準
    static let normalTextMinimum = 4.5
    /// 大きな文字の基準
    static let largeTextMinimum = 3.0

    static func between(_ first: PaletteColor, _ second: PaletteColor) -> Double {
        let lighter = max(relativeLuminance(first), relativeLuminance(second))
        let darker = min(relativeLuminance(first), relativeLuminance(second))
        return (lighter + 0.05) / (darker + 0.05)
    }

    private static func relativeLuminance(_ color: PaletteColor) -> Double {
        0.2126 * linearize(color.red) + 0.7152 * linearize(color.green) + 0.0722 * linearize(color.blue)
    }

    private static func linearize(_ channel: Double) -> Double {
        channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
    }
}
