@testable import HiraganaMatchingGame
import SwiftUI
import Testing

@Suite("ゲーム画面の場面ともっちー（#74 PR5）")
struct GameScreenStateTests {
    @Test("場面: 終わっていなければ、答えの表示と正誤で決まる")
    func phaseWhilePlaying() {
        #expect(GamePhase.make(showFeedback: false, lastAnswerCorrect: false, isGameCompleted: false) == .asking)
        #expect(GamePhase.make(showFeedback: true, lastAnswerCorrect: false, isGameCompleted: false) == .revealing)
        #expect(GamePhase.make(showFeedback: true, lastAnswerCorrect: true, isGameCompleted: false) == .praising)
    }

    @Test("場面: 終わったら、答えを見せていてもいなくても「おわり」（#141 (b)。時間切れを含む）")
    func phaseIsFinishedWhenCompleted() {
        for (feedback, correct) in [(false, false), (true, true), (true, false)] {
            #expect(GamePhase.make(showFeedback: feedback, lastAnswerCorrect: correct, isGameCompleted: true) == .finished)
        }
    }

    @Test("もっちー: 出題はふつう、ヒント中はかんがえる、正解はにっこり、まちがいはおうえん")
    func mocchiLines() {
        #expect(GameMocchiLine.make(phase: .asking, currentHiragana: "か", isHintShown: false)
            == GameMocchiLine(expression: .normal, text: "「か」は どれかな？"))
        #expect(GameMocchiLine.make(phase: .asking, currentHiragana: "か", isHintShown: true)
            == GameMocchiLine(expression: .think, text: "「か」は どれかな？"))
        #expect(GameMocchiLine.make(phase: .praising, currentHiragana: "か", isHintShown: false)
            == GameMocchiLine(expression: .happy, text: "できたね！"))
        #expect(GameMocchiLine.make(phase: .revealing, currentHiragana: "か", isHintShown: false)
            == GameMocchiLine(expression: .cheer, text: "おしいね！ こたえは これだよ"))
        #expect(GameMocchiLine.make(phase: .finished, currentHiragana: "か", isHintShown: false) == nil)
    }

    @Test("出題とほめる文は、チュートリアルのもっちーと同じ話し方")
    func sameVoiceAsTutorial() {
        #expect(AccessibilityText.gameQuestion("あ") == AccessibilityText.tutorialQuestion)
        #expect(AccessibilityText.gamePraise == AccessibilityText.tutorialPraise)
    }

    @Test("時間切れで終わった後に答えても、スコア・星・記録・表示は変わらない（#141 (a)）")
    func answersAfterTimeoutAreIgnored() throws {
        let service = LevelProgressionService(forTesting: true)
        let viewModel = GameViewModel(levelProgressionService: service, isTestMode: true)
        viewModel.startNewGame(level: 1)
        viewModel.handleTimerTick() // 残り 0 のまま tick → 時間切れ
        #expect(viewModel.isGameCompleted)
        let score = viewModel.score
        let stars = viewModel.earnedStars
        let recorded = service.getStarsForLevel(1)
        let logic = GameLogicService()
        let correct = try #require(viewModel.answerChoices.first {
            logic.isCorrectAnswer(hiragana: viewModel.currentHiragana, imageName: $0.imageName)
        })
        viewModel.selectAnswer(correct.imageName)
        #expect(viewModel.score == score)
        #expect(viewModel.earnedStars == stars)
        #expect(service.getStarsForLevel(1) == recorded)
        #expect(viewModel.showFeedback == false)
        #expect(viewModel.isProcessingAnswer == false)
    }

    @Test("時間切れの後に新しいゲームを始めると、出題の場面から答えられる（2 周目）")
    func newGameAfterTimeoutStartsFresh() throws {
        let viewModel = GameViewModel(levelProgressionService: LevelProgressionService(forTesting: true), isTestMode: true)
        viewModel.startNewGame(level: 1)
        viewModel.handleTimerTick()
        viewModel.startNewGame(level: 1)
        let phase = GamePhase.make(
            showFeedback: viewModel.showFeedback,
            lastAnswerCorrect: viewModel.lastAnswerCorrect,
            isGameCompleted: viewModel.isGameCompleted
        )
        #expect(phase == .asking)
        let choice = try #require(viewModel.answerChoices.first)
        viewModel.selectAnswer(choice.imageName)
        // テストモードは答えるとすぐ次の問題へ進むので、進み具合が増えたことで「受け付けた」を見る
        #expect(viewModel.getCurrentProgress() > 0)
    }

    /// 実際の待ち時間で動かすため、isTestMode: false にし、音だけ記録用にする
    private func makeTimedViewModel() -> (GameViewModel, RecordingSpeech) {
        let speech = RecordingSpeech()
        let viewModel = GameViewModel(
            audioService: AudioService.createForTesting(audioManager: AudioManager(isTestMode: true, speech: speech)),
            levelProgressionService: LevelProgressionService(forTesting: true),
            isTestMode: false
        )
        viewModel.startNewGame(level: 1)
        return (viewModel, speech)
    }

    private func choice(in viewModel: GameViewModel, correct: Bool) throws -> HiraganaItem {
        let logic = GameLogicService()
        return try #require(viewModel.answerChoices.first {
            logic.isCorrectAnswer(hiragana: viewModel.currentHiragana, imageName: $0.imageName) == correct
        })
    }

    @Test("正解の読み上げを待っている間に時間切れになったら、終了画面の上で単語を読まない（最終レビュー I2）")
    func noPraiseSpeechAfterTimeout() async throws {
        let (viewModel, speech) = makeTimedViewModel()
        viewModel.selectAnswer(try choice(in: viewModel, correct: true).imageName)
        viewModel.handleTimerTick() // 残り 0 → 時間切れ
        // 読み上げの途中で時間切れになったときは、終わるときに声を止める（completeGame の stopAllAudio）
        #expect(speech.stopCount >= 1)
        try await Task.sleep(for: .seconds(1.2)) // 正解音の待ち（0.6 秒）より長く待つ
        #expect(speech.calls.filter { $0.hasPrefix("text:") }.isEmpty, "\(speech.calls)")
    }

    @Test("まちがいの答えを読む前に時間切れになったら、終了画面の上で正解の単語を読まない（最終レビュー I2）")
    func noRevealSpeechAfterTimeout() async throws {
        let (viewModel, speech) = makeTimedViewModel()
        viewModel.selectAnswer(try choice(in: viewModel, correct: false).imageName)
        viewModel.handleTimerTick()
        try await Task.sleep(for: .seconds(1.2))
        #expect(speech.calls.filter { $0.hasPrefix("text:") }.isEmpty, "\(speech.calls)")
    }

    @Test("横に並べるのは iPhone の横向きだけ（高さが compact で、幅 > 高さ）。iPad の横向きは今までの並べ方（最終レビュー I3）")
    func wideLayoutOnlyOnPhoneLandscape() {
        // iPhone SE の横向き（幅も高さも compact）
        #expect(GameLayout.isWide(width: 667, height: 375, verticalSizeClass: .compact))
        // 縦向き
        #expect(!GameLayout.isWide(width: 375, height: 667, verticalSizeClass: .regular))
        // iPad の横向き（高さは regular）
        #expect(!GameLayout.isWide(width: 1194, height: 834, verticalSizeClass: .regular))
        // サイズクラスがまだ決まっていないとき
        #expect(!GameLayout.isWide(width: 667, height: 375, verticalSizeClass: nil))
    }
}
