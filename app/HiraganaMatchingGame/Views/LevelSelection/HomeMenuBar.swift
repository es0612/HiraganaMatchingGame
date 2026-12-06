import SwiftUI

/// ホームの下に固定するメニューの帯（#74 PR4）。スクロールしなくても、コレクション・実績・設定を押せる
struct HomeMenuBar: View {
    let onSelect: (HomeMenuItem) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(HomeMenuItem.allCases) { item in
                Button {
                    let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                    impactFeedback.impactOccurred()
                    onSelect(item)
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: item.systemImage)
                            .font(AppFont.rounded(.title3))
                            .foregroundStyle(AppPalette.skyDeep.color)
                        Text(item.title)
                            .font(AppFont.rounded(.caption))
                            .foregroundStyle(AppPalette.ink.color)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityIdentifier("home.menu.\(item)")
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background(AppPalette.white.color)
        // 影は 1 種類だけ（下向き）なので、上の境目は細い線で示す
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppPalette.ink.color.opacity(0.1))
                .frame(height: 1)
        }
    }
}
