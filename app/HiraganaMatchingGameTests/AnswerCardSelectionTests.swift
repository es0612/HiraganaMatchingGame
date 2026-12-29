@testable import HiraganaMatchingGame
import Testing

/// 正解の絵を、その文字のカードから毎回選ぶ (#120)。
/// 前は文字ごとに 1 枚に決まっていて、「あ ＝ ありの絵」と覚えれば答えられた。
@Suite("正解のカードを毎回選ぶ (#120)")
struct AnswerCardSelectionTests {
    private let repository = HiraganaItemRepository.shared

    /// 絵が言葉と別の物に見えるカード（こま 🌀・さくら 🍒・せみ 🦗・せなか ↩️・そで 👕・つる 🦩・つくえ 🪑・ぬま 🪨・むね 📦・わた ☁️）
    private let misleadingPictures: Set<String> = [
        "top", "cherry", "cicada", "back", "sleeve", "crane", "desk", "mud", "chest", "cotton"
    ]

    @Test("絵で伝わりにくい言葉（concept）と、絵が別の物に見えるカードだけを、正解から外している")
    func onlyUnclearCardsAreExcluded() {
        let excluded = repository.getAllHiraganaData().filter { !$0.canBeAnswer }
        let concepts = repository.getAllHiraganaData().filter { $0.category == "concept" }

        #expect(concepts.count == 12)
        #expect(Set(excluded.map(\.imageName)) == misleadingPictures.union(concepts.map(\.imageName)))
        #expect(excluded.count == 22)
    }

    /// 「せ」（せっけん）と「わ」（わ）は、伝わる絵が 1 枚しかない。絵を足したら、ここから外す
    @Test("「せ」「わ」のほかは、正解に使えるカードが 2 枚以上ある", arguments: HiraganaCatalog.allCharacters)
    func everyCharacterHasSeveralCandidates(character: String) {
        let candidates = repository.getAnswerCandidates(for: character)

        #expect(["せ", "わ"].contains(character) ? candidates.count == 1 : candidates.count >= 2)
        #expect(candidates.allSatisfy { $0.character == character && $0.canBeAnswer })
    }

    /// 1 回の出題で 46 文字が 1 問ずつ以上出る。200 回くり返すと、4 枚のうち 1 枚が一度も出ない確率は 10 の -25 乗ほど
    @Test("出題をくり返すと、正解に使えるカードが全部出て、外したカードは出ない")
    func questionsUseEveryCandidate() {
        let gameLogic = GameLogicService()
        var asked: Set<String> = []
        for _ in 0 ..< 200 {
            let questions = gameLogic.generateQuestionsForLevel(HiraganaCatalog.totalLevels, questionCount: 46)
            for question in questions {
                #expect(question.correctAnswer.character == question.hiragana)
                #expect(question.choices.filter { $0.character == question.hiragana } == [question.correctAnswer])
                asked.insert(question.correctAnswer.imageName)
            }
        }

        let candidates = repository.getAllHiraganaData().filter(\.canBeAnswer).map(\.imageName)
        #expect(asked == Set(candidates))
    }

    @Test("ヒントは、正解のカードの単語から作る", arguments: [
        ("rain", "「あめ」の「あ」だよ！"),
        ("ant", "「ありさん」の「あ」だよ！"),
        ("tree", "「き」だよ！"),
        ("antenna", "「あんてな」の「ん」だよ！電波をキャッチする細い棒の絵を探してね。"),
        ("bread", "「ぱん」の「ん」だよ！ことばの なかに「ん」が あるよ。")
    ])
    func hintUsesAnswerWord(imageName: String, expected: String) throws {
        let item = try #require(repository.getAllHiraganaData().first { $0.imageName == imageName })

        #expect(GameLogicService().generateHint(forCorrectAnswer: item) == expected)
    }

    @Test("正解に使うカードすべてで、ヒントがそのカードの単語で始まる")
    func everyHintStartsWithAnswerWord() {
        for item in repository.getAllHiraganaData().filter(\.canBeAnswer) {
            let word = WordMappingRepository.shared.getJapaneseWord(for: item.imageName) ?? ""
            #expect(!word.isEmpty, "\(item.imageName)")
            #expect(GameLogicService().generateHint(forCorrectAnswer: item).hasPrefix("「\(word)」"), "\(item.imageName)")
        }
    }

    @Test("ゲーム中のヒントは、今の問題の正解の絵を指す")
    func gameHintPointsToCurrentAnswer() {
        let viewModel = GameViewModel(isTestMode: true)
        for _ in 0 ..< 20 {
            viewModel.startNewGame(level: 1)
            let answer = viewModel.getCorrectAnswer()
            let word = WordMappingRepository.shared.getJapaneseWord(for: answer.imageName) ?? ""

            #expect(viewModel.getHint().hasPrefix("「\(word)」"))
            #expect(viewModel.answerChoices.contains(answer))
        }
    }
}
