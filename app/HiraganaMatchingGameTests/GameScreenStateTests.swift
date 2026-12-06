@testable import HiraganaMatchingGame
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
}
