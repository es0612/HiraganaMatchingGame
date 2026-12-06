import SwiftUI

/// 新しいレベルが開いたときの知らせ（#74 PR5 で B ポップの色ともっちーの話し方にそろえた）
struct LevelUnlockNotificationView: View {
    let unlockedLevel: Int
    let showNotification: Bool
    let onDismiss: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            // アニメーション付き鍵アイコン
            ZStack {
                Circle()
                    .fill(AppPalette.sunny.color)
                    .frame(width: 80, height: 80)
                    .scaleEffect(showNotification ? 1.0 : 0.5)
                    .animation(.spring(response: 0.6, dampingFraction: 0.7), value: showNotification)
                
                Image(systemName: "lock.open.fill")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(AppPalette.ink.color)
                    .scaleEffect(showNotification ? 1.0 : 0.3)
                    .animation(.spring(response: 0.8, dampingFraction: 0.6).delay(0.1), value: showNotification)
            }
            
            VStack(spacing: 8) {
                Text(AccessibilityText.gameUnlockTitle)
                    .font(AppFont.rounded(.title2))
                    .foregroundStyle(AppPalette.ink.color)
                    .multilineTextAlignment(.center)
                    .scaleEffect(showNotification ? 1.0 : 0.8)
                    .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.2), value: showNotification)
                
                Text(AccessibilityText.gameUnlockMessage(level: unlockedLevel))
                    .font(AppFont.rounded(.headline))
                    .foregroundStyle(AppPalette.ink.color)
                    .multilineTextAlignment(.center)
                    .opacity(showNotification ? 1.0 : 0.0)
                    .animation(.easeIn(duration: 0.8).delay(0.4), value: showNotification)
            }
            
            Button {
                withAnimation(.easeOut(duration: 0.5)) {
                    onDismiss()
                }
            } label: {
                Text(AccessibilityText.gameUnlockClose)
                    .font(AppFont.rounded(.headline))
                    .foregroundStyle(AppPalette.ink.color)
                    .frame(width: 140, height: 48)
                    .background(AppPalette.sunny.color, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(30)
        // 影は形だけに付ける（中の文字に影を乗せない）
        .background {
            RoundedRectangle(cornerRadius: AppRadius.large)
                .fill(AppPalette.white.color)
                .appCardShadow()
        }
        .scaleEffect(showNotification ? 1.0 : 0.8)
        .opacity(showNotification ? 1.0 : 0.0)
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: showNotification)
    }
}

#Preview {
    ZStack {
        AppPalette.ink.color.opacity(0.3)
            .ignoresSafeArea()
        
        VStack(spacing: 40) {
            LevelUnlockNotificationView(
                unlockedLevel: 5,
                showNotification: true
            ) { print("Dismissed") }
            
            LevelUnlockNotificationView(
                unlockedLevel: 10,
                showNotification: false
            ) { print("Dismissed") }
        }
    }
}
