@testable import HiraganaMatchingGame
import Testing

@Suite("終了画面（#74 PR5）")
struct GameEndModelTests {
    @Test("見出しとおうえん: 星 0 はもっちーがおうえん、1 以上はにっこり")
    func expressionByStars() {
        let service = LevelProgressionService(forTesting: true)
        #expect(GameEndModel.make(level: 1, score: 0, totalQuestions: 5, earnedStars: 0, service: service).expression == .cheer)
        #expect(GameEndModel.make(level: 1, score: 5, totalQuestions: 5, earnedStars: 3, service: service).expression == .happy)
    }

    @Test("結果の文は ％ を使わず「5もんの うち 4もん せいかい」")
    func resultText() {
        #expect(AccessibilityText.gameResult(score: 4, total: 5) == "5もんの うち 4もん せいかい")
    }

    @Test("つぎの レベル: 次が開いていれば出す")
    func nextLevelWhenUnlocked() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 2)
        #expect(GameEndModel.make(level: 1, score: 4, totalQuestions: 5, earnedStars: 2, service: service).nextLevel == 2)
    }

    @Test("つぎの レベル: 今回が星 1 でも、前の記録で次が開いていれば出す")
    func nextLevelUsesUnlockNotThisGame() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 3)
        #expect(GameEndModel.make(level: 1, score: 3, totalQuestions: 5, earnedStars: 1, service: service).nextLevel == 2)
    }

    @Test("つぎの レベル: 次がロック中なら出さない")
    func nextLevelHiddenWhenLocked() {
        let service = LevelProgressionService(forTesting: true)
        #expect(GameEndModel.make(level: 1, score: 0, totalQuestions: 5, earnedStars: 0, service: service).nextLevel == nil)
    }

    @Test("つぎの レベル: 星 0 の時間切れでも、前の記録で次が開いていれば出す（今回の星では決めない）")
    func nextLevelShownAfterZeroStarTimeoutWhenUnlocked() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 3)
        let model = GameEndModel.make(level: 1, score: 0, totalQuestions: 5, earnedStars: 0, service: service)
        #expect(model.nextLevel == 2)
    }

    @Test("つぎの レベル: 最後のレベルでは出さない")
    func nextLevelHiddenAtLastLevel() {
        let service = LevelProgressionService(forTesting: true)
        let last = service.getTotalLevels()
        #expect(GameEndModel.make(level: last, score: 5, totalQuestions: 5, earnedStars: 3, service: service).nextLevel == nil)
    }

    @Test("つぎの レベル: やり直しで新しく開いたレベルがあれば、そこへ向ける（#164）")
    func nextLevelPointsToNewlyUnlockedLevel() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 2)
        service.completeLevel(2, earnedStars: 1)
        service.completeLevel(1, earnedStars: 3) // レベル 1 をやり直して、レベル 3 が開いた回
        let model = GameEndModel.make(level: 1, score: 5, totalQuestions: 5, earnedStars: 3, service: service, newlyUnlockedLevel: 3)
        #expect(model.nextLevel == 3)
    }

    @Test("つぎの レベル: 新しく開いたレベルがない回は、遊んだレベルの次（2 周目も今までどおり）")
    func nextLevelFallsBackToFollowingLevel() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 2)
        service.completeLevel(2, earnedStars: 1)
        service.completeLevel(1, earnedStars: 3)
        let model = GameEndModel.make(level: 1, score: 5, totalQuestions: 5, earnedStars: 3, service: service, newlyUnlockedLevel: nil)
        #expect(model.nextLevel == 2)
    }

    @Test("読み上げは、見出し・スター・結果の順")
    func accessibilitySummary() {
        let service = LevelProgressionService(forTesting: true)
        #expect(GameEndModel.make(level: 1, score: 4, totalQuestions: 5, earnedStars: 2, service: service).accessibilitySummary
            == "よく できたね！、スター 2こ（3こ中）、5もんの うち 4もん せいかい")
    }

    @Test("ボタンの文言")
    func buttonTexts() {
        #expect(AccessibilityText.gameNextLevel == "つぎの レベル")
        #expect(AccessibilityText.gameRetry == "もういちど")
        #expect(AccessibilityText.gameBack == "もどる")
    }

    @Test("レベルが開いたときの知らせは、もっちーの話し方（ひらがな）")
    func unlockTexts() {
        #expect(AccessibilityText.gameUnlockTitle == "あたらしい レベルが ひらいたよ！")
        #expect(AccessibilityText.gameUnlockMessage(level: 3) == "レベル 3で あそべるよ")
        #expect(AccessibilityText.gameUnlockClose == "とじる")
    }
}
