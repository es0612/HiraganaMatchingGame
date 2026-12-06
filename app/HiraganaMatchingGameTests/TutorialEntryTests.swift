import Foundation
@testable import HiraganaMatchingGame
import Testing

@Suite("チュートリアルの入口と動き（#74 PR3）")
struct TutorialEntryTests {
    @Test("初回は「あそぶ」でゲームに入る")
    func firstLaunchStartsGame() {
        #expect(TutorialEntry.firstLaunch.finishTitle == "あそぶ")
        #expect(TutorialEntry.firstLaunch.startsGame)
    }

    @Test("設定から開いたときは「とじる」で、ゲームに入らない")
    func settingsOnlyCloses() {
        #expect(TutorialEntry.settings.finishTitle == "とじる")
        #expect(!TutorialEntry.settings.startsGame)
    }

    @Test("視差効果を減らすがオンなら、はねない・ゆれない")
    func reduceMotionStopsMotion() {
        #expect(TutorialAnimation.bounceScale(reduceMotion: true) == 1.0)
        #expect(TutorialAnimation.shakeOffset(reduceMotion: true) == 0)
        #expect(TutorialAnimation.bounceScale(reduceMotion: false) == 1.15)
        #expect(TutorialAnimation.shakeOffset(reduceMotion: false) == 8)
    }
}
