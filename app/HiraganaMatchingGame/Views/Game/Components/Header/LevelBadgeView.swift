import SwiftUI

struct LevelBadgeView: View {
    let level: Int
    
    var body: some View {
        Text("レベル \(level)")
            .font(AppFont.rounded(.headline))
            .foregroundStyle(AppPalette.ink.color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            // 影は形だけに付ける（中の文字に影を乗せない）
            .background {
                Capsule()
                    .fill(AppPalette.white.color)
                    .appCardShadow()
            }
    }
}

#Preview {
    LevelBadgeView(level: 5)
        .padding()
}
