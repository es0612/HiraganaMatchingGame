import SwiftUI

/// アプリのアイコンと同じ絵を、iOS のアイコンの角丸で出す（「アプリについて」の表示。#74）
struct AppIconView: View {
    let size: CGFloat

    init(size: CGFloat = 1024) {
        self.size = size
    }

    var body: some View {
        Image(MocchiArt.appIcon)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.2237)) // iOS標準の角丸比率
            .accessibilityHidden(true)
    }
}

#Preview("App Icon") {
    AppIconView(size: 200)
}
