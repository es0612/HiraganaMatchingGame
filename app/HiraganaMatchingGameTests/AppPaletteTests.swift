@testable import HiraganaMatchingGame
import Testing

/// 新しい絵柄（B ポップ）の色と、文字と背景のコントラスト比（#74）
struct AppPaletteTests {
    @Test("黒と白のコントラスト比は 21、同じ色どうしは 1")
    func referenceValues() {
        #expect(abs(ContrastRatio.between(PaletteColor(hex: 0x000000), AppPalette.white) - 21.0) < 0.01)
        #expect(abs(ContrastRatio.between(AppPalette.sky, AppPalette.sky) - 1.0) < 0.01)
    }

    @Test("ふつうの文字に使う組み合わせは 4.5 以上")
    func normalTextPairsPass() {
        let pairs: [(PaletteColor, PaletteColor)] = [
            (AppPalette.ink, AppPalette.white), (AppPalette.ink, AppPalette.skyLight),
            (AppPalette.ink, AppPalette.sunny), (AppPalette.ink, AppPalette.sky),
            (AppPalette.ink, AppPalette.cheek), (AppPalette.white, AppPalette.skyDeep),
            (AppPalette.white, AppPalette.success), (AppPalette.white, AppPalette.error),
            // 補助の文字・消す系の行・リンク風の文字（#74 PR6）
            (AppPalette.inkSoft, AppPalette.white), (AppPalette.inkSoft, AppPalette.skyLight),
            (AppPalette.error, AppPalette.white), (AppPalette.skyDeep, AppPalette.white),
            // ゲートの「ちがうよ」の文と統計のアイコン（skyLight の上。どちらも 4.59）
            (AppPalette.error, AppPalette.skyLight), (AppPalette.skyDeep, AppPalette.skyLight)
        ]
        for (text, background) in pairs {
            #expect(ContrastRatio.between(text, background) >= ContrastRatio.normalTextMinimum)
        }
    }

    @Test("sky の上の白い文字は大きな文字の基準にも届かない。ボタンの背景は skyDeep を使う")
    func whiteOnSkyFailsSoButtonsUseSkyDeep() {
        #expect(ContrastRatio.between(AppPalette.white, AppPalette.sky) < ContrastRatio.largeTextMinimum)
    }

    @Test("比は色の順番によらない")
    func ratioIsSymmetric() {
        #expect(ContrastRatio.between(AppPalette.ink, AppPalette.sunny) == ContrastRatio.between(AppPalette.sunny, AppPalette.ink))
    }
}
