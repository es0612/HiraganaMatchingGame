@testable import HiraganaMatchingGame
import Testing

@Test("GameLogicService正解判定テスト", arguments: [
    ("ね", "cat", true),
    ("ね", "dog", false),
    ("か", "crab", true),
    ("か", "rabbit", false),
    ("あ", "ant", true),
    ("あ", "bear", false)
])
func answerValidation(hiragana: String, imageName: String, expected: Bool) {
    let gameLogic = GameLogicService()
    let result = gameLogic.isCorrectAnswer(hiragana: hiragana, imageName: imageName)
    
    #expect(result == expected)
}

@Test("ランダム選択肢生成テスト")
func randomChoicesGeneration() {
    let gameLogic = GameLogicService()
    let choices = gameLogic.generateChoices(for: "ね", count: 4)
    
    #expect(choices.count == 4)
    #expect(choices.contains { $0.character == "ね" })
    
    let uniqueChoices = Set(choices.map { $0.imageName })
    #expect(uniqueChoices.count == 4)
}

@Test("レベル問題生成テスト")
func levelQuestionGeneration() {
    let gameLogic = GameLogicService()
    let questions = gameLogic.generateQuestionsForLevel(1, questionCount: 5)
    
    #expect(questions.count == 5)
    
    let level1Characters = ["あ", "い", "う", "え", "お"]
    for question in questions {
        #expect(level1Characters.contains(question.hiragana))
        #expect(question.choices.count == 3)
    }
}

@Test("新しく増えた行の文字が必ず出題される：既定の 5 問 (#112)", arguments: Array(2 ... 9))
func newRowCharactersAreAlwaysAsked(level: Int) {
    let gameLogic = GameLogicService()
    let newRowCharacters = HiraganaCatalog.rows[level - 1].characters
    let levelCharacters = HiraganaCatalog.characters(upToLevel: level)
    
    // 出題はランダムなので、何回生成しても新しい行の文字が全部入っていることを確かめる
    for _ in 0 ..< 20 {
        let questions = gameLogic.generateQuestionsForLevel(level, questionCount: 5)
        let askedCharacters = Set(questions.map(\.hiragana))
        
        #expect(questions.count == 5)
        #expect(askedCharacters.isSuperset(of: newRowCharacters))
        #expect(askedCharacters.isSubset(of: levelCharacters))
    }
}

@Test("出題する文字の並び：新しい行が先、既習の行が後ろ (#112)")
func questionCharacterOrderPutsNewRowFirst() {
    let characters = HiraganaCatalog.characters(upToLevel: 8)
    let order = GameLogicService.questionCharacterOrder(forLevel: 8, characters: characters)
    
    #expect(order.count == characters.count)
    #expect(Set(order) == Set(characters))
    #expect(Set(order.prefix(3)) == ["や", "ゆ", "よ"])
}

@Test("出題する文字の並び：レベル 1 と最終レベルは全体から均等のまま (#112)", arguments: [1, HiraganaCatalog.totalLevels])
func questionCharacterOrderKeepsWholeSetForFirstAndLastLevel(level: Int) {
    let characters = HiraganaCatalog.characters(upToLevel: level)
    let order = GameLogicService.questionCharacterOrder(forLevel: level, characters: characters)
    
    #expect(order.count == characters.count)
    #expect(Set(order) == Set(characters))
}

/// 隣どうしが同じ文字になっている箇所の数
private func repeatCount(of keys: [String]) -> Int {
    zip(keys, keys.dropFirst()).filter { $0 == $1 }.count
}

/// どう並べても避けられない「続き」の数。いちばん多い文字がほかの文字の合計 + 1 を超えた分だけ続く
private func minimumRepeats(of keys: [String]) -> Int {
    let largest = Dictionary(keys.map { ($0, 1) }, uniquingKeysWith: +).values.max() ?? 0
    return max(0, largest - (keys.count - largest) - 1)
}

@Test("同じ文字が 2 問続かない：レベル 1 で 10 問・15 問 (#145)", arguments: [10, 15])
func levelOneQuestionsDoNotRepeatConsecutively(questionCount: Int) {
    let gameLogic = GameLogicService()
    let levelCharacters = HiraganaCatalog.characters(upToLevel: 1)
    
    // 出題はランダムなので何回も生成して確かめる（直す前は 15 問で約半分の回に続いていた）。
    // 足りない分は無作為に埋めるので、1 つの文字が半分を超えるごくまれな回だけは避けきれない。その回も続く数は最小にする
    for _ in 0 ..< 300 {
        let asked = gameLogic.generateQuestionsForLevel(1, questionCount: questionCount).map(\.hiragana)
        
        #expect(asked.count == questionCount)
        #expect(Set(asked) == Set(levelCharacters))
        #expect(repeatCount(of: asked) == minimumRepeats(of: asked), "\(asked)")
    }
}

@Test("並べ方：同じ文字が半分以下なら必ず続かず、半分を超えても続く数は最小 (#145)", arguments: [
    ["あ", "あ", "あ", "い", "い", "い", "う", "う", "う", "え", "え", "え", "お", "お", "お"],
    ["あ", "あ", "あ", "あ", "あ", "あ", "あ", "あ", "い", "い", "い", "い", "い", "い", "い"],
    ["あ", "あ", "あ", "あ", "あ", "い", "う", "え", "お"],
    ["あ", "あ", "あ", "あ", "あ", "あ", "い", "い", "う", "う"],
    ["あ"],
    [String]()
])
func orderingAvoidsConsecutiveRepeats(keys: [String]) {
    for _ in 0 ..< 200 {
        let ordered = GameLogicService.orderAvoidingConsecutiveRepeats(keys) { $0 }
        
        #expect(ordered.sorted() == keys.sorted())
        #expect(repeatCount(of: ordered) == minimumRepeats(of: keys), "\(ordered)")
    }
}

@Test("スコア計算テスト", arguments: [
    (5, 5, 3),
    (4, 5, 2),
    (3, 5, 1),
    (2, 5, 0),
    (0, 5, 0)
])
func scoreCalculation(correctAnswers: Int, totalQuestions: Int, expectedStars: Int) {
    let gameLogic = GameLogicService()
    let stars = gameLogic.calculateStars(correctAnswers: correctAnswers, totalQuestions: totalQuestions)
    
    #expect(stars == expectedStars)
}

@Test("難易度別のスター基準：閾値ちょうどと、閾値の間の正解率 (#57)", arguments: [
    // 普通 100 / 80 / 60
    (GameDifficulty.normal, 199, 200, 2), // 99.5%
    (.normal, 160, 200, 2), // 80%
    (.normal, 159, 200, 1), // 79.5%
    (.normal, 120, 200, 1), // 60%
    (.normal, 119, 200, 0), // 59.5%
    // 簡単 100 / 90 / 80
    (.easy, 199, 200, 2),
    (.easy, 180, 200, 2), // 90%
    (.easy, 179, 200, 1), // 89.5%
    (.easy, 160, 200, 1), // 80%
    (.easy, 159, 200, 0),
    // 難しい 100 / 75 / 50
    (.hard, 199, 200, 2),
    (.hard, 150, 200, 2), // 75%
    (.hard, 149, 200, 1), // 74.5%
    (.hard, 100, 200, 1), // 50%
    (.hard, 99, 200, 0)
])
func starThresholdsByDifficulty(difficulty: GameDifficulty, correctAnswers: Int, totalQuestions: Int, expectedStars: Int) {
    let settings = UserSettings()
    settings.difficulty = difficulty
    let gameLogic = GameLogicService(userSettings: settings)

    #expect(gameLogic.calculateStars(correctAnswers: correctAnswers, totalQuestions: totalQuestions) == expectedStars)
}

// レベル解放判定テストは削除：LevelProgressionServiceに統一されました

@Test("ゲーム統計計算テスト")
func gameStatsCalculation() {
    let gameLogic = GameLogicService()
    let stats = gameLogic.calculateGameStats(correctAnswers: 4, totalQuestions: 5, timeTaken: 120)
    
    #expect(stats.accuracy == 0.8)
    #expect(stats.timeElapsed == 120)
    #expect(stats.averageResponseTime == 24.0)
}
