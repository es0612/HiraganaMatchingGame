import SwiftUI

/// ゲーム中の「ヒント」ボタン。ヒントの設定がオフなら出さない（終わったあとのボタンは GameEndView。#74 PR5）
struct NextButtonView: View {
    let showHints: Bool
    let onShowHint: () -> Void
    
    @ViewBuilder
    var body: some View {
        if showHints {
            Button {
                onShowHint()
            } label: {
                Text("ヒント")
                    .font(AppFont.rounded(.headline))
                    .foregroundStyle(AppPalette.ink.color)
                    .lineLimit(1)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(AppPalette.sunny.color, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        NextButtonView(showHints: true) {}
        NextButtonView(showHints: false) {}
    }
    .padding()
}
