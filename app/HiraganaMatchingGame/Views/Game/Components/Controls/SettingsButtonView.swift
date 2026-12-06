import SwiftUI

/// ゲーム中の「もどる」ボタン（名前は昔のまま。#74 PR5 で文言をひらがなにした）
struct SettingsButtonView: View {
    let onBackToLevelSelection: () -> Void
    
    var body: some View {
        Button {
            onBackToLevelSelection()
        } label: {
            Text(AccessibilityText.gameBack)
                .font(AppFont.rounded(.headline))
                .foregroundStyle(AppPalette.ink.color)
                .lineLimit(1)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(AppPalette.white.color, in: Capsule())
                .overlay { Capsule().stroke(AppPalette.ink.color.opacity(0.15), lineWidth: 2) }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    SettingsButtonView {
        print("Back button tapped")
    }
    .padding()
}
