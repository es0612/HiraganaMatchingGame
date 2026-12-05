@testable import HiraganaMatchingGame
import Testing
import UIKit

/// もっちーの画像（#74 PR2）。切り抜きと正規化は scripts/design/cutout-foreground.swift --trim --size 900
struct MocchiAssetTests {
    static let characterAssets = MocchiExpression.allCases.map(\.assetName) + [MocchiArt.holdingCard]

    @Test("キャラの画像がアプリに入っていて、900px 以上ある（起動画面の 280pt × 3 倍）", arguments: characterAssets)
    func assetExists(name: String) throws {
        let image = try #require(UIImage(named: name))
        #expect(image.size.width * image.scale >= 900)
    }

    @Test("四隅が透明（背景の青が残っていない）", arguments: characterAssets)
    func cornersAreTransparent(name: String) throws {
        let alpha = try AlphaMap(name: name)
        let last = alpha.size - 1
        for (column, row) in [(0, 0), (last, 0), (0, last), (last, last)] {
            #expect(alpha.value(column: column, row: row) == 0, "\(name) の (\(column), \(row))")
        }
    }

    @Test("足元の行がそろっている（表情を切り替えても立ち位置が跳ねない）", arguments: characterAssets)
    func feetAreAligned(name: String) throws {
        let alpha = try AlphaMap(name: name)
        let bottomRow = try #require((0 ..< alpha.size).reversed().first { row in
            (0 ..< alpha.size).contains { alpha.value(column: $0, row: row) > 8 }
        })
        let footMargin = Double(alpha.size - 1 - bottomRow) / Double(alpha.size)
        #expect(abs(footMargin - 0.04) <= 0.01, "\(name) の足元の余白 \(footMargin)")
    }

    @Test("カードの「あ」の輪の中は透けていない（Vision が閉じた部分を背景として抜くため、スクリプトが埋める）")
    func holdingCardLetterLoopIsOpaque() throws {
        // 原画の輪の中心 (338, 427) を --trim --size 900 の座標に直した位置（scripts/design/cutout-foreground.swift の bounds 202 184 620 636 から）
        let alpha = try AlphaMap(name: MocchiArt.holdingCard)
        for column in 222 ... 226 {
            for row in 350 ... 354 {
                #expect(alpha.value(column: column, row: row) == 255, "(\(column), \(row))")
            }
        }
    }

    @Test("表情の名前と画像の名前の対応、アイコンの絵")
    func assetNames() {
        #expect(MocchiExpression.happy.assetName == "MocchiHappy")
        #expect(MocchiExpression.allCases.count == 4)
        #expect(UIImage(named: MocchiArt.appIcon) != nil)
    }
}

/// 画像の alpha を、上の行から順に読めるようにしたもの（正方形の画像だけを扱う）
private struct AlphaMap {
    let size: Int
    private let pixels: [UInt8]

    init(name: String) throws {
        let cgImage = try #require(UIImage(named: name)?.cgImage)
        let size = cgImage.width
        try #require(cgImage.height == size)
        var pixels = [UInt8](repeating: 0, count: size * size * 4)
        let context = try #require(CGContext(
            data: &pixels,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))
        self.size = size
        self.pixels = pixels
    }

    /// row 0 が画像の上端
    func value(column: Int, row: Int) -> UInt8 {
        pixels[(row * size + column) * 4 + 3]
    }
}
