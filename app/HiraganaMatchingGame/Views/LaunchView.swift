import Foundation
import SwiftUI

/// 起動画面の動きの値。「視差効果を減らす」がオンなら動かさない（#74）
enum LaunchAnimation {
    /// もっちーの最初の大きさ（1.0 = 等倍）
    static func initialScale(reduceMotion: Bool) -> CGFloat {
        reduceMotion ? 1.0 : 0.5
    }
    
    /// 文字の最初の不透明度
    static func initialTextOpacity(reduceMotion: Bool) -> Double {
        reduceMotion ? 1.0 : 0
    }
    
    /// 文字のフェードインの長さ（秒）
    static func textFadeDuration(reduceMotion: Bool) -> Double {
        reduceMotion ? 0 : 0.6
    }
}

/// 起動画面。B ポップの青の上に、「あ」カードを持つもっちーとアプリ名を出す（#74）
struct LaunchView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false
    
    let onComplete: () -> Void
    
    var body: some View {
        GeometryReader { geometry in
            let artSize = min(min(geometry.size.width, geometry.size.height) * 0.6, 280)
            ZStack {
                AppPalette.sky.color
                    .ignoresSafeArea()
                
                // 縦に収まらないとき（横向きの SE など）は、絵の右に文字を並べる
                ViewThatFits(in: .vertical) {
                    VStack(spacing: 24) {
                        mocchi(size: artSize)
                        titles
                    }
                    HStack(spacing: 32) {
                        mocchi(size: artSize)
                        titles
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            if reduceMotion {
                hasAppeared = true
            } else {
                withAnimation(.spring(response: 1.0, dampingFraction: 0.6)) {
                    hasAppeared = true
                }
            }
            
            // 一定時間後に完了
            DispatchQueue.main.asyncAfter(deadline: .now() + AppConstants.Timing.launchDuration) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    onComplete()
                }
            }
        }
        // ContentView の上限は NavigationStack にだけ付いていて、起動画面には届かない
        .appTextSizeLimit()
    }
    
    private func mocchi(size: CGFloat) -> some View {
        Image(MocchiArt.holdingCard)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .scaleEffect(hasAppeared ? 1.0 : LaunchAnimation.initialScale(reduceMotion: reduceMotion))
            .accessibilityLabel(AccessibilityText.launchMocchi)
            .accessibilityIdentifier("launch.mocchi")
    }
    
    private var titles: some View {
        VStack(spacing: 8) {
            Text("ひらがな")
                .font(AppFont.rounded(.largeTitle))
                .accessibilityIdentifier("launch.title")
            Text("マッチングゲーム")
                .font(AppFont.rounded(.title2))
            Text("楽しくひらがなを覚えよう！")
                .font(AppFont.rounded(.headline))
                .accessibilityIdentifier("launch.tagline")
        }
        .foregroundStyle(AppPalette.ink.color)
        .multilineTextAlignment(.center)
        .opacity(hasAppeared ? 1.0 : LaunchAnimation.initialTextOpacity(reduceMotion: reduceMotion))
        .animation(
            .easeInOut(duration: LaunchAnimation.textFadeDuration(reduceMotion: reduceMotion)).delay(reduceMotion ? 0 : 0.8),
            value: hasAppeared
        )
    }
}

#Preview {
    LaunchView {}
}
