import SwiftUI

/// 文字は SF Rounded の太字にそろえる。Dynamic Type に追従させるため、固定の大きさは使わない（#74）
enum AppFont {
    static func rounded(_ style: Font.TextStyle) -> Font {
        .system(style, design: .rounded, weight: .bold)
    }
}
