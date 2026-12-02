@testable import HiraganaMatchingGame
import Testing

/// 実績「スピードマスター」は、実際に出した問題数で 1 問あたりの平均時間を出して判定する (#142)。
/// 以前は「レベル × 2（最低 5）」で割っていたので、下の 2 つは以前の式だと結果が逆になる値にしている。
@Suite("スピードマスターの判定 (#142)")
struct SpeedRunAchievementTests {
    @Test("5 問を 59 秒（1 問約 12 秒）では取れない（以前の式ではレベル 10 だと 59 / 20 = 2.95 秒で取れていた）")
    func slowGameWithFewQuestionsDoesNotQualify() {
        #expect(!AchievementService.isSpeedRun(time: 59, questionCount: 5, stars: 3))
    }

    @Test("15 問を 30 秒（1 問 2 秒）なら取れる（以前の式ではレベル 1 だと 30 / 5 = 6 秒で取れなかった）")
    func fastGameWithManyQuestionsQualifies() {
        #expect(AchievementService.isSpeedRun(time: 30, questionCount: 15, stars: 3))
    }

    @Test("平均 3 秒ちょうどは取れ、それより遅いと取れない（「以下」で判定する）")
    func thresholdIsInclusive() {
        #expect(AchievementService.speedRunAverageSecondsLimit == 3.0)
        #expect(AchievementService.isSpeedRun(time: 30, questionCount: 10, stars: 2))
        #expect(!AchievementService.isSpeedRun(time: 30.5, questionCount: 10, stars: 2))
    }

    @Test("星が 2 つ未満なら、速くても取れない")
    func requiresAtLeastTwoStars() {
        #expect(!AchievementService.isSpeedRun(time: 5, questionCount: 5, stars: 1))
        #expect(!AchievementService.isSpeedRun(time: 5, questionCount: 5, stars: 0))
    }

    @Test("問題数が 0 のときは取れない（0 で割らない）")
    func zeroQuestionsDoesNotQualify() {
        #expect(!AchievementService.isSpeedRun(time: 0, questionCount: 0, stars: 3))
    }
}
