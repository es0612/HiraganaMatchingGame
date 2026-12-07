@testable import HiraganaMatchingGame
import Testing

/// ヒントは問題ごとに出し直す（#159）。
/// 以前はヒントを View の State で持ち、押してから 5 秒たつまで消えなかったので、
/// 正解して次の問題に変わっても、前の文字のヒントと「かんがえる」顔が残っていた。
@Suite("ヒントの出し方 (#159)")
struct HintStateTests {
    private func startedGame() -> GameViewModel {
        let viewModel = GameViewModel(isTestMode: true) // 実 Audio / asyncAfter をテスト後に残さない
        viewModel.startNewGame(level: 1)
        return viewModel
    }

    @Test("出題中に押すと、今の文字のヒントが出る")
    func hintShowsForCurrentCharacter() {
        let viewModel = startedGame()

        viewModel.requestHint()

        #expect(viewModel.hintText == viewModel.getHint())
    }

    @Test("ヒントを出して正解し、次の問題に変わったら、ヒントは消えている")
    func hintIsClearedOnNextQuestion() {
        let viewModel = startedGame()
        viewModel.requestHint()
        #expect(viewModel.hintText != nil)

        // テストモードでは答えたあとすぐ次の問題へ進む
        viewModel.selectAnswer(viewModel.getCorrectAnswer().imageName)

        #expect(viewModel.currentQuestion == 2)
        #expect(viewModel.hintText == nil)
        // 次の問題で押し直すと、次の文字のヒントになる（同じ文字が続く回でも、ヒントは出し直したもの）
        viewModel.requestHint()
        #expect(viewModel.hintText == viewModel.getHint())
    }

    @Test("まちがえて正解を見せている間・ほめている間は、ヒントを受け付けない")
    func hintIsIgnoredDuringFeedback() {
        let viewModel = startedGame()
        viewModel.showFeedback = true

        let generation = viewModel.requestHint()

        #expect(generation == nil)
        #expect(viewModel.hintText == nil)
    }

    @Test("答えたら、出していたヒントは消える")
    func answeringClearsHint() throws {
        let viewModel = startedGame()
        viewModel.requestHint()
        let wrong = viewModel.answerChoices.first { $0.imageName != viewModel.getCorrectAnswer().imageName }

        viewModel.selectAnswer(try #require(wrong).imageName)

        #expect(viewModel.hintText == nil)
    }

    @Test("ゲームが終わったあとは、ヒントを受け付けない")
    func hintIsIgnoredAfterGameEnds() {
        let viewModel = startedGame()
        for _ in 0 ..< viewModel.totalQuestions {
            viewModel.selectAnswer(viewModel.getCorrectAnswer().imageName)
        }
        #expect(viewModel.isGameCompleted)

        #expect(viewModel.requestHint() == nil)
        #expect(viewModel.hintText == nil)
    }

    @Test("前に押したヒントの自動で閉じる予約は、後で開き直したヒントを閉じない")
    func staleAutoHideDoesNotCloseNewerHint() {
        let viewModel = startedGame()
        let first = viewModel.requestHint()
        viewModel.hideHint()
        let second = viewModel.requestHint()
        #expect(first != second)

        // 1 回目の 5 秒が先に来ても、2 回目のヒントは残る
        viewModel.hideHint(generation: first)
        #expect(viewModel.hintText != nil)

        // 2 回目の予約なら閉じる
        viewModel.hideHint(generation: second)
        #expect(viewModel.hintText == nil)
    }

    @Test("× で閉じると消える")
    func closeButtonHidesHint() {
        let viewModel = startedGame()
        viewModel.requestHint()

        viewModel.hideHint()

        #expect(viewModel.hintText == nil)
    }
}
