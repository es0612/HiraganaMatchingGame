@testable import HiraganaMatchingGame
import Testing

/// 新しいレベルが開いた知らせを、どのレベルで出すか（#164）
@Suite("レベルが開いた知らせ（#164）")
struct LevelUnlockNoticeTests {
    private func unlocked(_ service: LevelProgressionService) -> Set<Int> {
        LevelUnlockNotice.unlockedLevels(in: service)
    }

    @Test("開いているレベルの集合: はじめはレベル 1 だけ。星 2 でレベル 2 が入る")
    func unlockedLevels() {
        let service = LevelProgressionService(forTesting: true)
        #expect(unlocked(service) == [1])
        service.completeLevel(1, earnedStars: 2)
        #expect(unlocked(service) == [1, 2])
    }

    @Test("遊んだレベルの次が初めて開いたら、そのレベルを知らせる（今までどおり）")
    func nextLevelOpens() {
        let service = LevelProgressionService(forTesting: true)
        let before = unlocked(service)
        service.completeLevel(1, earnedStars: 3)
        #expect(LevelUnlockNotice.level(before: before, after: unlocked(service)) == 2)
    }

    @Test("前のレベルをやり直して星が増え、遊んだレベルの次ではないレベルが開いたら、そのレベルを知らせる")
    func replayOpensFartherLevel() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 2) // 合計 2 → レベル 2 が開く
        service.completeLevel(2, earnedStars: 1) // 合計 3。レベル 3 は 4 が要るので閉じたまま
        let before = unlocked(service)
        #expect(before == [1, 2])

        service.completeLevel(1, earnedStars: 3) // レベル 1 をやり直す。合計 4 → レベル 3 が開く

        #expect(LevelUnlockNotice.level(before: before, after: unlocked(service)) == 3)
    }

    @Test("1 回で 2 つ開いたら、小さいほうを知らせる（PO 判断 2026-12-11）")
    func twoLevelsOpenAtOnce() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 3) // 合計 3 → レベル 2 が開く
        let before = unlocked(service)

        service.completeLevel(2, earnedStars: 3) // 合計 6 → レベル 3（4）と レベル 4（6）が同時に開く

        let after = unlocked(service)
        #expect(after.subtracting(before) == [3, 4])
        #expect(LevelUnlockNotice.level(before: before, after: after) == 3)
    }

    @Test("何も開かなかったら、知らせない")
    func nothingNew() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 2)
        let before = unlocked(service)
        service.completeLevel(2, earnedStars: 1)
        #expect(LevelUnlockNotice.level(before: before, after: unlocked(service)) == nil)
    }

    @Test("ゲームの前の記録がなければ、知らせない（開いているレベルを全部「新しい」と数えない）")
    func noRecordBeforeGame() {
        #expect(LevelUnlockNotice.level(before: nil, after: [1, 2, 3]) == nil)
    }

    @Test("ゲームが終わったと分かる時点で、星の記録と開いたレベルは保存済み（終了画面と知らせはこの順序に頼る）")
    func recordIsSavedByTheTimeGameIsCompleted() {
        let service = LevelProgressionService(forTesting: true)
        let viewModel = GameViewModel(levelProgressionService: service, isTestMode: true)
        let before = unlocked(service)
        viewModel.startNewGame(level: 1)

        for _ in 0 ..< viewModel.totalQuestions {
            viewModel.selectAnswer(viewModel.getCorrectAnswer().imageName)
        }

        #expect(viewModel.isGameCompleted)
        #expect(service.getStarsForLevel(1) == 3)
        #expect(LevelUnlockNotice.level(before: before, after: unlocked(service)) == 2)
    }

    @Test("知らせた次の回（2 周目）は、同じレベルをもう一度知らせない")
    func secondRoundDoesNotRepeat() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 2)
        service.completeLevel(2, earnedStars: 1)
        let beforeFirst = unlocked(service)
        service.completeLevel(1, earnedStars: 3)
        #expect(LevelUnlockNotice.level(before: beforeFirst, after: unlocked(service)) == 3)

        // 「もういちど」で同じレベルを遊び直す。ゲームの前の記録は取り直す
        let beforeSecond = unlocked(service)
        service.completeLevel(1, earnedStars: 3)
        #expect(LevelUnlockNotice.level(before: beforeSecond, after: unlocked(service)) == nil)
    }
}
