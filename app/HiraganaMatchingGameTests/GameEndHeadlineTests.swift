@testable import HiraganaMatchingGame
import Testing

/// ゲームの終わりの見出しは、最後の 1 問の正誤ではなく星の数で決める (#129)。#74 PR5 で GameEndModel に移した
@Suite("終わりの画面の見出し (#129)")
struct GameEndHeadlineTests {
    @Test("終わりの見出しは星の数で 3 段階に分ける")
    func completedHeadlineByStars() {
        #expect(GameEndModel.headline(earnedStars: 3) == "すごい！ ぜんぶ せいかい！")
        for stars in [1, 2] {
            #expect(GameEndModel.headline(earnedStars: stars) == "よく できたね！")
        }
        #expect(GameEndModel.headline(earnedStars: 0) == "さいごまで がんばったね！")
    }

    @Test("星が 0〜3 の外でも、いちばん近い段階の見出しになる")
    func outOfRangeStarsClamp() {
        #expect(GameEndModel.headline(earnedStars: -1) == "さいごまで がんばったね！")
        #expect(GameEndModel.headline(earnedStars: 4) == "すごい！ ぜんぶ せいかい！")
    }
}

/// まちがえたときの ❌💔😢 と、ゲームが終わったあとの回答ごとの粒は出さない (#129)
@Suite("回答ごとの粒 (#129)")
struct AnswerParticlesTests {
    @Test("粒は、途中で正解したときだけ出す")
    func onlyCorrectMidGame() {
        #expect(ParticleEffectView.shouldShow(showFeedback: true, lastAnswerCorrect: true, isGameCompleted: false, reduceMotion: false))
        #expect(!ParticleEffectView.shouldShow(showFeedback: true, lastAnswerCorrect: false, isGameCompleted: false, reduceMotion: false))
    }

    @Test("ゲームが終わったら、最後に正解していても回答ごとの粒は出さない（お祝いは紙吹雪）")
    func noParticlesAfterCompletion() {
        #expect(!ParticleEffectView.shouldShow(showFeedback: true, lastAnswerCorrect: true, isGameCompleted: true, reduceMotion: false))
    }

    @Test("「視差効果を減らす」が ON のときと、答えを見せていないときは出さない")
    func respectsReduceMotionAndFeedback() {
        #expect(!ParticleEffectView.shouldShow(showFeedback: true, lastAnswerCorrect: true, isGameCompleted: false, reduceMotion: true))
        #expect(!ParticleEffectView.shouldShow(showFeedback: false, lastAnswerCorrect: true, isGameCompleted: false, reduceMotion: false))
    }

    @Test("16 通りのうち、粒を出すのは「答えを見せている・正解・終わっていない・視差効果 OFF」の 1 通りだけ")
    func allCombinations() {
        var shown: [[Bool]] = []
        for showFeedback in [false, true] {
            for correct in [false, true] {
                for completed in [false, true] {
                    for reduceMotion in [false, true]
                        where ParticleEffectView.shouldShow(
                            showFeedback: showFeedback,
                            lastAnswerCorrect: correct,
                            isGameCompleted: completed,
                            reduceMotion: reduceMotion
                        ) {
                        shown.append([showFeedback, correct, completed, reduceMotion])
                    }
                }
            }
        }
        #expect(shown == [[true, true, false, false]])
    }
}
