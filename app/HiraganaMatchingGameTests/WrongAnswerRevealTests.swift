import Foundation
@testable import HiraganaMatchingGame
import Testing

/// 間違えたときに正解を見せる（#82）
@Suite("間違えたら正解を見せる (#82)")
struct WrongAnswerRevealTests {
    // MARK: - 選択肢の印

    @Test("答えを見せていない間は、どの選択肢にも印を付けない")
    func noMarksWhileNotRevealing() {
        let mark = AnswerChoiceMark.mark(for: "dog", isRevealing: false, revealedAnswer: "dog", selectedAnswer: "fish")
        #expect(mark == .none)
    }

    @Test("答えを見せている間は、正解に ○、選んだ絵に ×、ほかは薄くする")
    func marksWhileRevealing() {
        func mark(_ name: String) -> AnswerChoiceMark {
            AnswerChoiceMark.mark(for: name, isRevealing: true, revealedAnswer: "dog", selectedAnswer: "fish")
        }
        #expect(mark("dog") == .correct)
        #expect(mark("fish") == .wrongSelection)
        #expect(mark("boat") == .dimmed)
    }

    @Test("VoiceOver は、正解を「こたえ」、選んだ絵を「えらんだ絵」と読む")
    func accessibilityLabelsForMarks() {
        #expect(AccessibilityText.answerChoice(reading: "いぬ", mark: .correct) == "いぬの絵、こたえ")
        #expect(AccessibilityText.answerChoice(reading: "さかな", mark: .wrongSelection) == "さかなの絵、えらんだ絵")
        #expect(AccessibilityText.answerChoice(reading: "ふね", mark: .dimmed) == "ふねの絵")
        #expect(AccessibilityText.answerChoice(reading: "ふね", mark: .none) == "ふねの絵")
    }

    // MARK: - ViewModel

    @Test("間違えたら、正解の絵と選んだ絵を覚えておく")
    func wrongAnswerRemembersCorrectAndSelected() throws {
        let viewModel = GameViewModel(isTestMode: true)
        viewModel.startNewGame(level: 1)
        let correct = viewModel.getCorrectAnswer().imageName
        let wrong = try #require(viewModel.answerChoices.map(\.imageName).first { $0 != correct })

        viewModel.selectAnswer(wrong)

        #expect(viewModel.lastAnswerCorrect == false)
        #expect(viewModel.revealedAnswer == correct)
        #expect(viewModel.selectedAnswer == wrong)
    }

    @Test("正解したら、見せる答えは残らない")
    func correctAnswerClearsReveal() throws {
        let viewModel = GameViewModel(isTestMode: true)
        viewModel.startNewGame(level: 1)
        let firstCorrect = viewModel.getCorrectAnswer().imageName
        let wrong = try #require(viewModel.answerChoices.map(\.imageName).first { $0 != firstCorrect })
        viewModel.selectAnswer(wrong)

        viewModel.selectAnswer(viewModel.getCorrectAnswer().imageName)

        #expect(viewModel.lastAnswerCorrect == true)
        #expect(viewModel.revealedAnswer == nil)
        #expect(viewModel.selectedAnswer == nil)
    }

    @Test("間違えたら、正解の単語を読み上げる")
    func wrongAnswerSpeaksCorrectWord() async throws {
        let speech = RecordingSpeech()
        let manager = AudioManager(isTestMode: true, speech: speech)
        let viewModel = GameViewModel(
            audioService: AudioService.createForTesting(audioManager: manager),
            isTestMode: true
        )
        viewModel.startNewGame(level: 1)
        let correct = viewModel.getCorrectAnswer().imageName
        let word = try #require(HiraganaDataManager.shared.getJapaneseWord(for: correct))
        let wrong = try #require(viewModel.answerChoices.map(\.imageName).first { $0 != correct })
        viewModel.selectAnswer(wrong)

        await viewModel.speakRevealedAnswer()

        #expect(speech.calls == ["text:\(word)"])
    }

    // MARK: - 待ち方
    //
    // 本物の時計では判定しない（#124）。CI や重い Mac では、テスト全体が数十秒止まることがある
    // （2026-11-22・12-02 の CI、12-07 の手元。関係のないテストも同じ長さだけ止まっていた）。
    // 「30 秒未満」のような判定は、待つ処理が正しくても落ちる。
    // 時計と sleep を外から渡し、偽の時計がどこまで進んだかと、sleep を呼んだ回数で判定する

    @Test("終わらない処理でも、最長の時間で待つのをやめる")
    func waitStopsAtLimit() async {
        let clock = FakeWaitClock()
        await FeedbackTiming.wait(atMost: 0.3, clock: clock.waitClock) {
            try? await Task.sleep(nanoseconds: 120_000_000_000)
        }
        // 50 ミリ秒ずつ 6 回待って、0.3 秒でやめる（小数の誤差を避けて、ナノ秒の整数で比べる）
        #expect(clock.sleepCount == 6)
        #expect(clock.elapsedNanoseconds == 300_000_000)
    }

    @Test("すぐ終わる処理なら、最長の時間まで待たない")
    func waitReturnsWhenDone() async {
        let clock = FakeWaitClock()
        await FeedbackTiming.wait(atMost: 60, clock: clock.waitClock) {}
        // 最長まで待つと 1200 回。終わったことに気づいて、その手前でやめる
        #expect(clock.sleepCount < 1200)
        #expect(clock.elapsed < 60)
    }

    // 偽の sleep はキャンセルされるまで戻らないので、壊れて固まったときのために上限を付ける
    @Test("待っている途中でキャンセルされたら、最長の時間を待たずにすぐやめる（画面を離れたとき）", .timeLimit(.minutes(5)))
    func waitStopsWhenCancelled() async {
        let clock = FakeWaitClock(sleepsUntilCancelled: true)
        let task = Task {
            await FeedbackTiming.wait(atMost: 60, clock: clock.waitClock) {
                try? await Task.sleep(nanoseconds: 120_000_000_000)
            }
        }
        await clock.waitForFirstSleep()
        task.cancel()
        await task.value
        // キャンセルの後は、もう待たない（空回りすると 1200 回まで増える）
        #expect(clock.sleepCount == 1)
        #expect(clock.elapsed < 60)
    }

    @Test("ゲームが終わったあと（時間切れなど）に次へ進む処理が走っても、何もしない")
    func finishFeedbackAfterGameCompletedDoesNothing() {
        let viewModel = GameViewModel(isTestMode: true)
        viewModel.startNewGame(level: 1)
        viewModel.handleTimerTick() // 残り時間 0 のまま tick → 時間切れで終了
        #expect(viewModel.isGameCompleted)
        viewModel.showFeedback = true
        let hiragana = viewModel.currentHiragana

        viewModel.finishFeedback(isLastQuestion: false)

        #expect(viewModel.showFeedback == true)
        #expect(viewModel.currentHiragana == hiragana)
    }

    @Test("今より早く次の問題へ進まないよう、最低の待ち時間の残りを返す")
    func remainingWaitKeepsMinimum() {
        #expect(FeedbackTiming.remainingWait(elapsed: 0.5, minimum: 1.5) == 1.0)
        #expect(FeedbackTiming.remainingWait(elapsed: 3.0, minimum: 1.5) == 0)
    }
}

/// 待ち方のテスト用の偽の時計（#124）。sleep を呼ぶたびに、その長さだけ時刻を進める
private final class FakeWaitClock: @unchecked Sendable {
    private let lock = NSLock()
    private var nanoseconds: UInt64 = 0
    private var sleeps = 0
    private let sleepsUntilCancelled: Bool

    /// `sleepsUntilCancelled` が true のときは、キャンセルされるまで sleep から戻らない
    init(sleepsUntilCancelled: Bool = false) {
        self.sleepsUntilCancelled = sleepsUntilCancelled
    }

    var elapsedNanoseconds: UInt64 {
        lock.withLock { nanoseconds }
    }

    var elapsed: TimeInterval {
        Double(elapsedNanoseconds) / 1_000_000_000
    }

    var sleepCount: Int {
        lock.withLock { sleeps }
    }

    var waitClock: WaitClock {
        WaitClock(
            now: { Date(timeIntervalSinceReferenceDate: self.elapsed) },
            sleep: { await self.sleep($0) }
        )
    }

    /// 待つ処理が最初の sleep に入るまで待つ。回数で打ち切り、本物の時間では判定しない
    func waitForFirstSleep() async {
        for _ in 0 ..< 100_000 where sleepCount == 0 {
            try? await Task.sleep(nanoseconds: 1_000_000)
        }
    }

    private func sleep(_ duration: UInt64) async {
        lock.withLock {
            nanoseconds += duration
            sleeps += 1
        }
        if sleepsUntilCancelled {
            try? await Task.sleep(nanoseconds: 3_600_000_000_000)
        } else {
            // 別の Task（operation）が動く時間を渡す
            try? await Task.sleep(nanoseconds: 1_000_000)
        }
    }
}
