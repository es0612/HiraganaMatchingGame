@testable import HiraganaMatchingGame
import Testing
import UIKit

/// もっちーの画像（#74 PR2）。切り抜きは scripts/design/cutout-foreground.swift（表情は mocchi-expressions.sh の --crop、カードを持つ姿は --trim。どちらも --size 900）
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

    /// Vision は絵の中の閉じた部分（「あ」の輪の中など）も背景として抜くことがあり、スクリプトが元の絵で埋める。
    /// 埋める前の「あ」の輪は 2,419px、残してよい手と体のすき間（本物の背景）は 233px だった（900px の画像で）。
    /// 座標を決め打ちしないので、絵を作り直してもこのテストはそのまま効く
    @Test("絵の中に閉じた大きな透明部分がない（「あ」の輪の中などが透けていない）", arguments: characterAssets)
    func noLargeEnclosedTransparentRegion(name: String) throws {
        let alpha = try AlphaMap(name: name)
        let largest = alpha.enclosedTransparentRegionSizes().max() ?? 0
        #expect(largest < 1000, "\(name) の閉じた透明部分 \(largest)px")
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

    /// ほぼ透明（alpha 8 以下）な部分のうち、画像の縁につながっていないものの大きさ（px）
    func enclosedTransparentRegionSizes() -> [Int] {
        let count = size * size
        var seen = [Bool](repeating: false, count: count)
        var sizes: [Int] = []
        for start in 0 ..< count where !seen[start] && pixels[start * 4 + 3] <= 8 {
            var stack = [start]
            seen[start] = true
            var regionSize = 0
            var touchesEdge = false
            while let index = stack.popLast() {
                regionSize += 1
                let column = index % size, row = index / size
                if column == 0 || row == 0 || column == size - 1 || row == size - 1 { touchesEdge = true }
                for (x, y) in [(column + 1, row), (column - 1, row), (column, row + 1), (column, row - 1)]
                    where (0 ..< size).contains(x) && (0 ..< size).contains(y) {
                    let next = y * size + x
                    if !seen[next], pixels[next * 4 + 3] <= 8 {
                        seen[next] = true
                        stack.append(next)
                    }
                }
            }
            if !touchesEdge { sizes.append(regionSize) }
        }
        return sizes
    }
}
