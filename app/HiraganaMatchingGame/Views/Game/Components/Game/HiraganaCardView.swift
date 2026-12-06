import SwiftUI

struct HiraganaCardView: View {
    let currentHiragana: String
    let showFeedback: Bool
    let score: Int
    var scale: GameLayoutScale = .regular
    let onSoundButtonTapped: () -> Void
    
    var body: some View {
        ZStack {
            // 背景カード（B ポップの黄色い「あ」カード）
            RoundedRectangle(cornerRadius: AppRadius.large)
                .fill(AppPalette.sunny.color)
                .frame(width: scale.hiraganaCardSize, height: scale.hiraganaCardSize)
                .appCardShadow()
            
            // ひらがな文字を完全に中央配置
            Text(currentHiragana)
                .font(.system(size: scale.hiraganaFontSize, weight: .bold, design: .rounded))
                .foregroundStyle(AppPalette.ink.color)
                .frame(width: scale.hiraganaCardSize, height: scale.hiraganaCardSize)
                .scaleEffect(showFeedback ? 1.2 : 1.0)
                .rotationEffect(.degrees(showFeedback && score > 0 ? 10 : 0))
                .animation(.spring(response: 0.6, dampingFraction: 0.7), value: showFeedback)
                .animation(.spring(response: 0.6, dampingFraction: 0.7), value: currentHiragana)
            
            // サウンドボタンを右上に配置
            VStack {
                HStack {
                    Spacer()
                    SoundButtonView(
                        currentHiragana: currentHiragana,
                        onSoundButtonTapped: onSoundButtonTapped
                    )
                    .offset(x: -15, y: 15)
                }
                Spacer()
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        HiraganaCardView(
            currentHiragana: "あ",
            showFeedback: false,
            score: 0
        ) {
            print("Sound button tapped")
        }
        
        HiraganaCardView(
            currentHiragana: "き",
            showFeedback: true,
            score: 1
        ) {
            print("Sound button tapped")
        }
    }
    .padding()
}
