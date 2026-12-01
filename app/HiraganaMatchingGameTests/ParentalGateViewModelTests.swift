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

@Suite("保護者ゲート (#113)")
struct ParentalGateViewModelTests {
    private func makeViewModel(
        _ pairs: [(Int, Int)],
        speech: RecordingSpeech = RecordingSpeech()
    ) -> ParentalGateViewModel {
        let sequence = OperandSequence(pairs)
        let manager = AudioManager(isTestMode: true, speech: speech)
        return ParentalGateViewModel(
            audioService: AudioService.createForTesting(audioManager: manager),
            makeOperands: { sequence.next() }
        )
    }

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
        #expect(viewModel.input == "")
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
        #expect(viewModel.input == "")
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
        for _ in 0..<200 {
            let (lhs, rhs) = ParentalGateViewModel.randomOperands()
            #expect((11...19).contains(lhs))
            #expect((2...9).contains(rhs))
        }
    }

    @Test("開いたら「おうちのひとを よんでね」を読み上げる")
    func announceSpeaksPrompt() async {
        let speech = RecordingSpeech()
        let viewModel = makeViewModel([(12, 7)], speech: speech)
        await viewModel.announce()
        #expect(speech.calls == ["text:おうちのひとを よんでね"])
    }
}
