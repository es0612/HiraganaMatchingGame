import Foundation
@testable import HiraganaMatchingGame
import Testing

@Suite("チュートリアルの練習の 1 問（#74 PR3）")
struct TutorialViewModelTests {
    private func makeViewModel(voiceOver: Bool = false) -> (TutorialViewModel, RecordingSpeech) {
        let speech = RecordingSpeech()
        let manager = AudioManager(isTestMode: true, speech: speech)
        let viewModel = TutorialViewModel(audioService: AudioService.createForTesting(audioManager: manager)) { voiceOver }
        return (viewModel, speech)
    }

    private func choice(_ id: String, in viewModel: TutorialViewModel) throws -> TutorialChoice {
        try #require(viewModel.choices.first { $0.id == id })
    }

    @Test("最初は出題で、もっちーはふつう")
    func startsWithQuestion() {
        let (viewModel, _) = makeViewModel()
        #expect(viewModel.phase == .question)
        #expect(viewModel.expression == .normal)
        #expect(viewModel.bubbleText == AccessibilityText.tutorialQuestion)
    }

    @Test("選択肢は 3 枚で、正解は「ありさん」の 🐜 だけ")
    func choicesHaveOneAnt() throws {
        let (viewModel, _) = makeViewModel()
        #expect(viewModel.choices.count == 3)
        #expect(viewModel.choices.filter(\.isCorrect).map(\.id) == ["ant"])
        let ant = try choice("ant", in: viewModel)
        #expect(ant.emoji == "🐜")
        #expect(ant.word == "ありさん")
        for item in viewModel.choices {
            #expect(item.emoji == EmojiRepository.shared.getEmojiForImageName(item.id))
            #expect(item.word == WordMappingRepository.shared.getJapaneseWord(for: item.id))
        }
    }

    @Test("まちがいの選択肢は「あ」で始まらず、絵文字も正解と違う（ConfusableDistractorTests と同じ考え）")
    func distractorsAreNotConfusable() {
        let (viewModel, _) = makeViewModel()
        for item in viewModel.choices where !item.isCorrect {
            #expect(!item.word.hasPrefix("あ"), "\(item.word)")
            #expect(item.emoji != "🐜", "\(item.emoji)")
        }
    }

    @Test("まちがえると、やりなおしになり、もっちーはおうえん、やりなおしの文を読む")
    func wrongChoiceAsksAgain() async throws {
        let (viewModel, speech) = makeViewModel()
        await viewModel.choose(try choice("cat", in: viewModel))
        #expect(viewModel.phase == .retry)
        #expect(viewModel.expression == .cheer)
        #expect(viewModel.bubbleText == AccessibilityText.tutorialRetry)
        #expect(speech.calls.last == "text:\(AccessibilityText.tutorialRetry)")
    }

    @Test("正解すると、ほめる場面になり、もっちーはにっこり、ほめる文を読む")
    func correctChoicePraises() async throws {
        let (viewModel, speech) = makeViewModel()
        await viewModel.choose(try choice("ant", in: viewModel))
        #expect(viewModel.phase == .praise)
        #expect(viewModel.expression == .happy)
        #expect(speech.calls.last == "text:\(AccessibilityText.tutorialPraise)")
    }

    @Test("まちがえた後でも、正解すればほめる")
    func correctAfterRetryPraises() async throws {
        let (viewModel, _) = makeViewModel()
        await viewModel.choose(try choice("watermelon", in: viewModel))
        await viewModel.choose(try choice("ant", in: viewModel))
        #expect(viewModel.phase == .praise)
    }

    @Test("ほめた後の選択は何も起こさない")
    func choicesAfterPraiseAreIgnored() async throws {
        let (viewModel, speech) = makeViewModel()
        await viewModel.choose(try choice("ant", in: viewModel))
        let before = speech.calls
        await viewModel.choose(try choice("ant", in: viewModel))
        await viewModel.choose(try choice("cat", in: viewModel))
        #expect(viewModel.phase == .praise)
        #expect(speech.calls == before)
    }

    @Test("同じ瞬間の 2 回のタップ: 場面は待たずにその場で変わり、2 回目は受け付けない（最終レビュー Important 1）")
    func secondTapInSameMomentIsRejected() throws {
        let (viewModel, _) = makeViewModel()
        let ant = try choice("ant", in: viewModel)
        let cat = try choice("cat", in: viewModel)
        #expect(viewModel.select(ant))
        #expect(viewModel.phase == .praise)
        #expect(!viewModel.select(cat))
        #expect(viewModel.phase == .praise)
    }

    @Test("開いたとき、出題の文を読む")
    func announceSpeaksQuestion() async {
        let (viewModel, speech) = makeViewModel()
        await viewModel.announce()
        #expect(speech.calls == ["text:\(AccessibilityText.tutorialQuestion)"])
    }

    @Test("VoiceOver がオンなら、開いたときに自動では読まない")
    func announceIsSilentWhenVoiceOverIsRunning() async {
        let (viewModel, speech) = makeViewModel(voiceOver: true)
        await viewModel.announce()
        #expect(speech.calls.isEmpty)
    }

    @Test("「もういちど きく」は、VoiceOver がオンでも今の吹き出しを読む")
    func replaySpeaksEvenWhenVoiceOverIsRunning() async throws {
        let (viewModel, speech) = makeViewModel(voiceOver: true)
        await viewModel.choose(try choice("cat", in: viewModel))
        await viewModel.replay()
        #expect(speech.calls.last == "text:\(AccessibilityText.tutorialRetry)")
    }

    @Test("説明文は合わせて 30 字以下（物差し①、空白は数えない）")
    func explanationIsShort() {
        let count = TutorialViewModel.explanationTexts.joined().filter { !$0.isWhitespace }.count
        #expect(count <= 30, "\(count) 字")
    }
}
