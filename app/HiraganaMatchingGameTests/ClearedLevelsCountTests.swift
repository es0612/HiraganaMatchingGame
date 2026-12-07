@testable import HiraganaMatchingGame
import Testing

/// 「クリア」は星 1 以上のレベルだけを数える（PO 判断 2026-12-05、#150 の対応案 (a)）。
/// 以前は一度でも遊んだレベルを数えていたので、レベル 10 を星 0 で 1 回遊ぶだけで「ひらがなマスター」が取れた。
/// レベル選択の「クリア済み」（`LevelProgressionService` の星 1 以上）と同じ定義にする。
@Suite("クリアしたレベルの数え方 (#150)")
struct ClearedLevelsCountTests {
    private func stats(level: Int, bestStars: Int) -> LevelStatistics {
        LevelStatistics(
            level: level,
            bestStars: bestStars,
            bestAccuracy: 0,
            bestTime: 60,
            totalAttempts: 1,
            averageStars: Double(bestStars),
            lastPlayed: nil
        )
    }

    @Test("星 0 で遊んだだけのレベルは数えない")
    func zeroStarLevelIsNotCleared() {
        let all = [1: stats(level: 1, bestStars: 2), 2: stats(level: 2, bestStars: 0)]
        #expect(LevelStatisticsService.clearedLevelsCount(in: all) == 1)
    }

    @Test("星 1 は数える（「以上」で判定する）")
    func oneStarCounts() {
        #expect(LevelStatisticsService.clearedLevelsCount(in: [3: stats(level: 3, bestStars: 1)]) == 1)
    }

    @Test("レベル 1〜9 を星 2、レベル 10 を星 0 で遊んだだけなら 9 で、「ひらがなマスター」の 10 に届かない")
    func level10WithZeroStarsStaysBelowTen() {
        var all: [Int: LevelStatistics] = [:]
        for level in 1 ... 9 {
            all[level] = stats(level: level, bestStars: 2)
        }
        all[10] = stats(level: 10, bestStars: 0)
        #expect(LevelStatisticsService.clearedLevelsCount(in: all) == 9)
    }

    @Test("10 レベルすべて星 1 以上なら 10")
    func allTenLevelsCleared() {
        var all: [Int: LevelStatistics] = [:]
        for level in 1 ... 10 {
            all[level] = stats(level: level, bestStars: 1)
        }
        #expect(LevelStatisticsService.clearedLevelsCount(in: all) == 10)
    }

    @Test("まだ遊んでいなければ 0")
    func emptyIsZero() {
        #expect(LevelStatisticsService.clearedLevelsCount(in: [:]) == 0)
    }
}
