import SwiftUI

struct SoundButtonView: View {
    let currentHiragana: String
    let onSoundButtonTapped: () -> Void
    
    var body: some View {
        Button {
            print("🎯 Sound button tapped for: \(currentHiragana)")
            onSoundButtonTapped()
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.title3)
                .foregroundStyle(AppPalette.skyDeep.color)
                .frame(width: 44, height: 44)
                // 影は形だけに付ける（中の文字に影を乗せない）
                .background {
                    Circle()
                        .fill(AppPalette.white.color)
                        .appCardShadow()
                }
        }
        .scaleEffect(1.0)
        .animation(.easeInOut(duration: 0.1), value: currentHiragana)
        .accessibilityLabel("ひらがなの音を聞く")
        .accessibilityHint("\(currentHiragana)の音声を再生します")
    }
}

#Preview {
    SoundButtonView(currentHiragana: "あ") {
        print("Sound button tapped")
    }
    .padding()
}
