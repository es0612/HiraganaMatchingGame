@testable import HiraganaMatchingGame
import Testing

/// 起動画面の動き（#74 PR2）。「視差効果を減らす」がオンなら動かさない
struct LaunchAnimationTests {
    @Test("視差効果を減らすがオンなら、もっちーは等倍で、文字は最初から見えている")
    func reduceMotionShowsEverythingAtOnce() {
        #expect(LaunchAnimation.initialScale(reduceMotion: true) == 1.0)
        #expect(LaunchAnimation.initialTextOpacity(reduceMotion: true) == 1.0)
        #expect(LaunchAnimation.textFadeDuration(reduceMotion: true) == 0)
    }

    @Test("ふだんは、もっちーが 0.5 倍から大きくなり、文字は 0.6 秒でフェードインする")
    func defaultAnimates() {
        #expect(LaunchAnimation.initialScale(reduceMotion: false) == 0.5)
        #expect(LaunchAnimation.initialTextOpacity(reduceMotion: false) == 0)
        #expect(LaunchAnimation.textFadeDuration(reduceMotion: false) == 0.6)
    }
}
