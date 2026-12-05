@testable import HiraganaMatchingGame
import SwiftUI
import Testing
import UIKit

/// 「アプリについて」のアイコン表示は、新しいアイコン（B ポップ）と同じ絵（#74 PR2）
@MainActor
struct AppIconViewTests {
    @Test("背景は sky で、角は iOS のアイコンの角丸で透明")
    func rendersSkyBackgroundWithRoundedCorners() throws {
        let renderer = ImageRenderer(content: AppIconView(size: 100))
        renderer.scale = 1
        let cgImage = try #require(renderer.cgImage)
        let pixels = try RGBAPixels(cgImage)

        #expect(pixels.alpha(x: 2, y: 2) == 0)
        let (red, green, blue) = pixels.rgb(x: 50, y: 3)
        // 絵は Gemini の JPEG で、背景は #3BA2E8 前後（sky そのものではない）。前のピンクとは 190 以上離れる
        let sky = AppPalette.sky
        let tolerance = 16.0 / 255
        #expect(abs(Double(red) / 255 - sky.red) <= tolerance, "red \(red)")
        #expect(abs(Double(green) / 255 - sky.green) <= tolerance, "green \(green)")
        #expect(abs(Double(blue) / 255 - sky.blue) <= tolerance, "blue \(blue)")
    }
}

/// 画像を sRGB の RGBA8 で読み出したもの（y = 0 が上端）
private struct RGBAPixels {
    let width: Int
    private let data: [UInt8]

    init(_ cgImage: CGImage) throws {
        width = cgImage.width
        var data = [UInt8](repeating: 0, count: cgImage.width * cgImage.height * 4)
        let sRGB = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(
            data: &data,
            width: cgImage.width,
            height: cgImage.height,
            bitsPerComponent: 8,
            bytesPerRow: cgImage.width * 4,
            space: sRGB,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height))
        self.data = data
    }

    func alpha(x: Int, y: Int) -> UInt8 {
        data[(y * width + x) * 4 + 3]
    }

    func rgb(x: Int, y: Int) -> (UInt8, UInt8, UInt8) {
        let index = (y * width + x) * 4
        return (data[index], data[index + 1], data[index + 2])
    }
}
