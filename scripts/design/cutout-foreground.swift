// Gemini で作ったキャラの絵から、Vision で背景を抜いた PNG を作る（#74）
//
// 使い方:
//   swift scripts/design/cutout-foreground.swift <入力> <出力> [--trim] [--size N] [--background RRGGBB]
//
//   --trim        透明でない範囲で切り、長いほうの辺 ÷ 0.92 を 1 辺とする正方形の枠に置く。
//                 横は中央、縦は足元（範囲の下端）を枠の下から 4% の位置にそろえる。
//                 表情を切り替えても、大きさと立ち位置が跳ねないようにするため。
//   --size N      最後に N×N に縮める
//   --background  抜いた絵をその色の上に重ね、透明なしで書き出す（ダークのアイコン用。--trim とは一緒に使わない）
//
// 前景が見つからないときは終了コード 1。
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import Vision

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

var positional: [String] = []
var trim = false
var size: Int?
var background: String?
var arguments = CommandLine.arguments.dropFirst().makeIterator()
while let argument = arguments.next() {
    switch argument {
    case "--trim": trim = true
    case "--size":
        guard let value = arguments.next(), let number = Int(value), number > 0 else { fail("--size には正の整数を渡す") }
        size = number
    case "--background":
        guard let value = arguments.next(), value.count == 6, UInt32(value, radix: 16) != nil else { fail("--background は RRGGBB") }
        background = value
    default: positional.append(argument)
    }
}
guard positional.count == 2 else { fail("使い方: cutout-foreground.swift <入力> <出力> [--trim] [--size N] [--background RRGGBB]") }
if trim, background != nil { fail("--trim と --background は一緒に使わない") }

let inputURL = URL(fileURLWithPath: positional[0])
let outputURL = URL(fileURLWithPath: positional[1])
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CIContext()

let handler = VNImageRequestHandler(url: inputURL)
let request = VNGenerateForegroundInstanceMaskRequest()
do { try handler.perform([request]) } catch { fail("Vision の実行に失敗: \(error)") }
guard let observation = request.results?.first, !observation.allInstances.isEmpty else { fail("前景が見つからない: \(inputURL.path)") }
let maskedBuffer: CVPixelBuffer
do {
    maskedBuffer = try observation.generateMaskedImage(ofInstances: observation.allInstances, from: handler, croppedToInstancesExtent: false)
} catch { fail("切り抜きに失敗: \(error)") }
var image = CIImage(cvPixelBuffer: maskedBuffer)

/// alpha が 8 より大きい画素の範囲（Core Image の座標。原点は左下）
func opaqueBounds(of image: CIImage) -> CGRect {
    let extent = image.extent.integral
    let width = Int(extent.width), height = Int(extent.height)
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    context.render(image, toBitmap: &pixels, rowBytes: width * 4, bounds: extent, format: .RGBA8, colorSpace: sRGB)
    var minX = width, minY = height, maxX = -1, maxY = -1
    for row in 0..<height {
        for column in 0..<width where pixels[(row * width + column) * 4 + 3] > 8 {
            minX = min(minX, column); maxX = max(maxX, column)
            minY = min(minY, row); maxY = max(maxY, row)
        }
    }
    guard maxX >= 0 else { fail("透明でない画素がない") }
    // render(toBitmap:) の行 0 は画像の上端。Core Image の y（下が 0）に直す
    return CGRect(x: extent.minX + CGFloat(minX), y: extent.minY + CGFloat(height - 1 - maxY),
                  width: CGFloat(maxX - minX + 1), height: CGFloat(maxY - minY + 1))
}

if trim {
    let bounds = opaqueBounds(of: image)
    let side = (max(bounds.width, bounds.height) / 0.92).rounded(.up)
    let footMargin = (side * 0.04).rounded()
    let offsetX = (side - bounds.width) / 2 - bounds.minX
    let offsetY = footMargin - bounds.minY
    let canvas = CGRect(x: 0, y: 0, width: side, height: side)
    image = image.cropped(to: bounds)
        .transformed(by: CGAffineTransform(translationX: offsetX, y: offsetY))
        .composited(over: CIImage(color: .clear).cropped(to: canvas))
        .cropped(to: canvas)
}

if let background {
    let hex = UInt32(background, radix: 16)!
    let color = CIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                        blue: CGFloat(hex & 0xFF) / 255, colorSpace: sRGB)!
    image = image.composited(over: CIImage(color: color).cropped(to: image.extent))
}

if let size {
    let scale = CGFloat(size) / image.extent.width
    let filter = CIFilter.lanczosScaleTransform()
    filter.inputImage = image
    filter.scale = Float(scale)
    filter.aspectRatio = 1
    image = filter.outputImage!.cropped(to: CGRect(x: 0, y: 0, width: size, height: size))
}

do {
    if background != nil {
        // 透明なし（アプリのアイコンは alpha を持てない）
        guard let cgImage = context.createCGImage(image, from: image.extent, format: .RGBA8, colorSpace: sRGB),
              let opaque = CGContext(data: nil, width: cgImage.width, height: cgImage.height, bitsPerComponent: 8,
                                     bytesPerRow: 0, space: sRGB, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            fail("書き出しの準備に失敗")
        }
        opaque.draw(cgImage, in: CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height))
        guard let flattened = opaque.makeImage(),
              let destination = CGImageDestinationCreateWithURL(outputURL as CFURL, "public.png" as CFString, 1, nil) else {
            fail("書き出しの準備に失敗")
        }
        CGImageDestinationAddImage(destination, flattened, nil)
        guard CGImageDestinationFinalize(destination) else { fail("書き出しに失敗") }
    } else {
        try context.writePNGRepresentation(of: image, to: outputURL, format: .RGBA8, colorSpace: sRGB)
    }
} catch { fail("書き出しに失敗: \(error)") }
print("wrote \(outputURL.path) \(Int(image.extent.width))x\(Int(image.extent.height))")
