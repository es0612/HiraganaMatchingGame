// ティンテッドのアイコンを作る（#74 PR2）。
// 使い方: swift scripts/design/tinted-icon.swift <明るいアイコン.png> <ダークのアイコン.png> <出力.png> [--thicken N]
//
// ダークのアイコン（切り抜きを ink に重ねたもの）を灰色にし、明暗の幅を広げる
// （「あ」と背景を黒、カードともっちーを白に近づける）。灰色だけだと、29px に縮めたとき
// 細い「あ」の線がカードの明るさと混ざって消えるので、--thicken で「あ」の線を N px 太くできる。
// 「あ」の場所は、明るいアイコンの黄色いカードの中にある暗い画素として探す。
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let arguments = CommandLine.arguments
guard arguments.count >= 4 else {
    fail("使い方: swift scripts/design/tinted-icon.swift <明るい.png> <ダーク.png> <出力.png> [--thicken N]")
}
var thicken = 0
if let index = arguments.firstIndex(of: "--thicken"), index + 1 < arguments.count, let value = Int(arguments[index + 1]) {
    thicken = value
}

struct Bitmap {
    let width: Int
    let height: Int
    var rgba: [UInt8]
}

func load(_ path: String) -> Bitmap {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
          let sRGB = CGColorSpace(name: CGColorSpace.sRGB)
    else { fail("読めない: \(path)") }
    var rgba = [UInt8](repeating: 0, count: image.width * image.height * 4)
    guard let context = CGContext(
        data: &rgba,
        width: image.width,
        height: image.height,
        bitsPerComponent: 8,
        bytesPerRow: image.width * 4,
        space: sRGB,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else { fail("描けない: \(path)") }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return Bitmap(width: image.width, height: image.height, rgba: rgba)
}

let light = load(arguments[1])
let dark = load(arguments[2])
guard light.width == dark.width, light.height == dark.height else { fail("2 枚の大きさが違う") }
let width = light.width, height = light.height, count = width * height

/// 1 画素ずつの max フィルタを縦横に分けてかける（半径 radius の正方形で広げる）
func dilate(_ mask: [Bool], radius: Int) -> [Bool] {
    guard radius > 0 else { return mask }
    var horizontal = [Bool](repeating: false, count: count)
    for row in 0 ..< height {
        for column in 0 ..< width where mask[row * width + column] {
            for x in max(0, column - radius) ... min(width - 1, column + radius) { horizontal[row * width + x] = true }
        }
    }
    var result = [Bool](repeating: false, count: count)
    for column in 0 ..< width {
        for row in 0 ..< height where horizontal[row * width + column] {
            for y in max(0, row - radius) ... min(height - 1, row + radius) { result[y * width + column] = true }
        }
    }
    return result
}

func luminance(_ bitmap: Bitmap, _ index: Int) -> Double {
    let red = Double(bitmap.rgba[index * 4]), green = Double(bitmap.rgba[index * 4 + 1]), blue = Double(bitmap.rgba[index * 4 + 2])
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue
}

// 黄色いカード（明るいアイコンで R・G が高く B が低い）と、その中の暗い「あ」
let yellow = (0 ..< count).map { index in
    light.rgba[index * 4] > 200 && light.rgba[index * 4 + 1] > 150 && light.rgba[index * 4 + 2] < 140
}
let nearCard = dilate(yellow, radius: 24)
let letter = (0 ..< count).map { nearCard[$0] && !yellow[$0] && luminance(light, $0) < 110 }
let card = dilate(yellow, radius: 2).enumerated().map { $0.element || letter[$0.offset] }
let thickLetter = dilate(letter, radius: thicken).enumerated().map { $0.element && card[$0.offset] }
print("card \(card.filter { $0 }.count)px, letter \(letter.filter { $0 }.count)px → \(thickLetter.filter { $0 }.count)px (thicken \(thicken))")

// 明暗の幅を広げる: 50 以下 → 0、215 以上 → 255
var gray = [UInt8](repeating: 0, count: count)
for index in 0 ..< count {
    let value = thickLetter[index] ? 0 : (luminance(dark, index) - 50) / 165 * 255
    gray[index] = UInt8(max(0, min(255, value.rounded())))
}

guard let grayContext = CGContext(
          data: &gray,
          width: width,
          height: height,
          bitsPerComponent: 8,
          bytesPerRow: width,
          space: CGColorSpace(name: CGColorSpace.genericGrayGamma2_2) ?? CGColorSpaceCreateDeviceGray(),
          bitmapInfo: CGImageAlphaInfo.none.rawValue
      ), let output = grayContext.makeImage(),
      let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: arguments[3]) as CFURL, UTType.png.identifier as CFString, 1, nil)
else { fail("書けない: \(arguments[3])") }
CGImageDestinationAddImage(destination, output, nil)
guard CGImageDestinationFinalize(destination) else { fail("書けない: \(arguments[3])") }
print("wrote \(arguments[3]) \(width)x\(height)")
