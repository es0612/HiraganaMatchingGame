import Foundation
@testable import HiraganaMatchingGame
import Testing

/// 決まった並びで演算子を返す（最後まで来たら最後の組を返し続ける）
private final class OperandSequence {
    private var pairs: [(Int, Int)]

    init(_ pairs: [(Int, Int)]) {
        self.pairs = pairs
    }

    func next() -> (Int, Int) {
        pairs.count > 1 ? pairs.removeFirst() : pairs[0]
    }
}

/// テストで進める時計
private final class TestClock {
    var now = Date(timeIntervalSince1970: 1_000_000)

    func advance(_ seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}

@Suite("保護者ゲート (#113)")
struct ParentalGateViewModelTests {
    private func makeStore() -> ParentalGateLockStore {
        guard let defaults = UserDefaults(suiteName: "ParentalGateViewModelTests.\(UUID().uuidString)") else {
            preconditionFailure("UserDefaults(suiteName:) が nil")
        }
        return ParentalGateLockStore(userDefaults: defaults)
    }

    private func makeViewModel(
        _ pairs: [(Int, Int)],
        speech: RecordingSpeech = RecordingSpeech(),
        store: ParentalGateLockStore? = nil,
        clock: TestClock = TestClock()
    ) -> ParentalGateViewModel {
        let sequence = OperandSequence(pairs)
        let manager = AudioManager(isTestMode: true, speech: speech)
        return ParentalGateViewModel(
            audioService: AudioService.createForTesting(audioManager: manager),
            lockStore: store ?? makeStore(),
            now: { clock.now },
            makeOperands: { sequence.next() }
        )
    }

    /// 12 + 7 = 19 の問題に 2 を入れてまちがえる（問題は 12 + 7 と 13 + 5 を交互に出す）
    private func answerWrong(_ viewModel: ParentalGateViewModel) {
        viewModel.tapDigit(2)
        _ = viewModel.submit()
    }

    private func answerCorrect(_ viewModel: ParentalGateViewModel) -> Bool {
        let answer = String(viewModel.problem.answer)
        for character in answer {
            viewModel.tapDigit(character.wholeNumberValue ?? -1)
        }
        return viewModel.submit()
    }

    private let alternating: [(Int, Int)] = Array(repeating: [(12, 7), (13, 5)], count: 10).flatMap { $0 }

    @Test("正しい答えなら通る")
    func correctAnswerPasses() {
        let viewModel = makeViewModel([(12, 7)])
        viewModel.tapDigit(1)
        viewModel.tapDigit(9)
        #expect(viewModel.submit() == true)
    }

    @Test("まちがえると、入力を空にして、前と違う式に替える")
    func wrongAnswerAlwaysChangesProblem() {
        let viewModel = makeViewModel([(12, 7), (12, 7), (13, 5)])
        viewModel.tapDigit(2)
        #expect(viewModel.submit() == false)
        #expect(viewModel.problem == ParentalGateProblem(lhs: 13, rhs: 5))
        #expect(viewModel.input.isEmpty)
        #expect(viewModel.showsWrongMessage == true)
    }

    @Test("3 けた目からは無視する")
    func inputIsLimitedToTwoDigits() {
        let viewModel = makeViewModel([(12, 7)])
        viewModel.tapDigit(1)
        viewModel.tapDigit(9)
        viewModel.tapDigit(5)
        #expect(viewModel.input == "19")
    }

    @Test("消すと最後の 1 けたを消す。空なら何も起きない")
    func deleteRemovesLastDigit() {
        let viewModel = makeViewModel([(12, 7)])
        viewModel.tapDigit(1)
        viewModel.tapDigit(9)
        viewModel.deleteDigit()
        #expect(viewModel.input == "1")
        viewModel.deleteDigit()
        viewModel.deleteDigit()
        #expect(viewModel.input.isEmpty)
    }

    @Test("何も入れずに OK なら、通らず、問題も替えない")
    func emptySubmitDoesNothing() {
        let viewModel = makeViewModel([(12, 7), (13, 5)])
        #expect(viewModel.submit() == false)
        #expect(viewModel.problem == ParentalGateProblem(lhs: 12, rhs: 7))
        #expect(viewModel.showsWrongMessage == false)
    }

    @Test("乱数の問題は 十一〜十九 たす 二〜九")
    func randomOperandsStayInRange() {
        for _ in 0 ..< 200 {
            let (lhs, rhs) = ParentalGateViewModel.randomOperands()
            #expect((11 ... 19).contains(lhs))
            #expect((2 ... 9).contains(rhs))
        }
    }

    @Test("開いたら「おうちのひとを よんでね」を読み上げる")
    func announceSpeaksPrompt() async {
        let speech = RecordingSpeech()
        let viewModel = makeViewModel([(12, 7)], speech: speech)
        await viewModel.announce()
        #expect(speech.calls == ["text:おうちのひとを よんでね"])
    }
    // MARK: - ロック (#143)

    @Test("3 回続けてまちがえるとロックする。2 回ではロックしない")
    func lockAfterThreeWrong() {
        let viewModel = makeViewModel(alternating)
        answerWrong(viewModel)
        answerWrong(viewModel)
        #expect(viewModel.isLocked == false)
        answerWrong(viewModel)
        #expect(viewModel.isLocked == true)
        #expect(viewModel.remainingLockSeconds() == 30)
    }

    @Test("正解すると、まちがいの回数は 0 に戻る")
    func correctResetsCount() {
        let store = makeStore()
        let first = makeViewModel(alternating, store: store)
        answerWrong(first)
        answerWrong(first)
        #expect(answerCorrect(first) == true)
        let second = makeViewModel(alternating, store: store)
        answerWrong(second)
        answerWrong(second)
        #expect(second.isLocked == false)
    }

    @Test("ロック中は数字も OK も受け付けない（正しい答えでも通らない）")
    func inputIgnoredWhileLocked() {
        let viewModel = makeViewModel(alternating)
        answerWrong(viewModel)
        answerWrong(viewModel)
        answerWrong(viewModel)
        viewModel.tapDigit(1)
        #expect(viewModel.input.isEmpty)
        #expect(answerCorrect(viewModel) == false)
    }

    @Test("30 秒たつとロックが明けて、入力できる")
    func lockExpiresAfter30Seconds() {
        let clock = TestClock()
        let viewModel = makeViewModel(alternating, clock: clock)
        answerWrong(viewModel)
        answerWrong(viewModel)
        answerWrong(viewModel)
        clock.advance(29)
        #expect(viewModel.remainingLockSeconds() == 1)
        clock.advance(1)
        #expect(viewModel.isLocked == false)
        viewModel.tapDigit(1)
        #expect(viewModel.input == "1")
    }

    @Test("ロック中に画面を開き直しても、ロックが続く")
    func lockSurvivesReopening() {
        let store = makeStore()
        let first = makeViewModel(alternating, store: store)
        answerWrong(first)
        answerWrong(first)
        answerWrong(first)
        let reopened = makeViewModel(alternating, store: store)
        #expect(reopened.isLocked == true)
    }

    @Test("まちがいの回数は、画面を開き直しても数え続ける")
    func countSurvivesReopening() {
        let store = makeStore()
        let first = makeViewModel(alternating, store: store)
        answerWrong(first)
        answerWrong(first)
        let reopened = makeViewModel(alternating, store: store)
        answerWrong(reopened)
        #expect(reopened.isLocked == true)
    }

    @Test("ロックが明けたあと、また 3 回まちがえると 2 回目のロックがかかる")
    func lockAgainAfterExpiry() {
        let clock = TestClock()
        let viewModel = makeViewModel(alternating, clock: clock)
        answerWrong(viewModel)
        answerWrong(viewModel)
        answerWrong(viewModel)
        clock.advance(30)
        answerWrong(viewModel)
        answerWrong(viewModel)
        #expect(viewModel.isLocked == false)
        answerWrong(viewModel)
        #expect(viewModel.isLocked == true)
        #expect(viewModel.remainingLockSeconds() == 30)
    }

    @Test("時計を戻されて終わりが遠くに見えても、待つのは最長 30 秒")
    func lockNeverExceedsDuration() {
        let clock = TestClock()
        let store = makeStore()
        store.lockedUntil = clock.now.addingTimeInterval(3600)
        let viewModel = makeViewModel(alternating, store: store, clock: clock)
        #expect(viewModel.remainingLockSeconds() == 30)
        clock.advance(29)
        #expect(viewModel.remainingLockSeconds() == 1)
        clock.advance(1)
        #expect(viewModel.isLocked == false)
    }

    // MARK: - Minor (#143)

    @Test("まちがえたあと数字を入れ直すと、まちがいの文を消す")
    func typingClearsWrongMessage() {
        let viewModel = makeViewModel(alternating)
        answerWrong(viewModel)
        #expect(viewModel.showsWrongMessage == true)
        viewModel.tapDigit(1)
        #expect(viewModel.showsWrongMessage == false)
    }

    @Test("通ったら「おうちのひとを よんでね」の読み上げを止める")
    func passingStopsSpeech() {
        let speech = RecordingSpeech()
        let viewModel = makeViewModel([(12, 7)], speech: speech)
        #expect(answerCorrect(viewModel) == true)
        #expect(speech.stopCount == 1)
    }

    @Test("まちがえたときに VoiceOver で読む文。3 回目はロックの文")
    func wrongAnnouncementText() {
        let viewModel = makeViewModel(alternating)
        answerWrong(viewModel)
        #expect(viewModel.wrongAnnouncement() == AccessibilityText.parentalGateWrong)
        answerWrong(viewModel)
        answerWrong(viewModel)
        #expect(viewModel.wrongAnnouncement() == AccessibilityText.parentalGateLocked(seconds: 30))
    }

    @Test("乱数が同じ組しか返さなくても、まちがえたあと止まらない")
    func nextProblemGivesUpAfterRetries() {
        let viewModel = makeViewModel([(12, 7)])
        answerWrong(viewModel)
        #expect(viewModel.problem == ParentalGateProblem(lhs: 12, rhs: 7))
        #expect(viewModel.input.isEmpty)
    }

    // MARK: - 最終レビューの Minor (#143)

    @Test("最後のまちがいから 10 分たったら、回数を数え直す")
    func wrongCountResetsAfterTenMinutes() {
        let clock = TestClock()
        let viewModel = makeViewModel(alternating, clock: clock)
        answerWrong(viewModel)
        answerWrong(viewModel)
        clock.advance(10 * 60 + 1)
        answerWrong(viewModel)
        #expect(viewModel.isLocked == false)
    }

    @Test("10 分たつ前なら、開き直しても回数は続く")
    func wrongCountContinuesWithinTenMinutes() {
        let clock = TestClock()
        let store = makeStore()
        let first = makeViewModel(alternating, store: store, clock: clock)
        answerWrong(first)
        answerWrong(first)
        clock.advance(10 * 60 - 1)
        let reopened = makeViewModel(alternating, store: store, clock: clock)
        answerWrong(reopened)
        #expect(reopened.isLocked == true)
    }

    @Test("ロックが明けても、3 回目の「ちがいます」の文は出ない")
    func wrongMessageHiddenAfterLock() {
        let clock = TestClock()
        let viewModel = makeViewModel(alternating, clock: clock)
        answerWrong(viewModel)
        answerWrong(viewModel)
        answerWrong(viewModel)
        clock.advance(30)
        #expect(viewModel.isLocked == false)
        #expect(viewModel.showsWrongMessage == false)
    }
}
