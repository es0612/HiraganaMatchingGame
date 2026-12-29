import Foundation

struct GameQuestion {
    let hiragana: String
    let choices: [HiraganaItem]
    let correctAnswer: HiraganaItem
}

class GameLogicService {
    private let hiraganaDataManager = HiraganaDataManager.shared
    private var userSettings: UserSettings?
    
    init(userSettings: UserSettings? = nil) {
        self.userSettings = userSettings
    }
    
    func isCorrectAnswer(hiragana: String, imageName: String) -> Bool {
        // そのひらがなに対応するすべての選択肢を取得
        let correctItems = hiraganaDataManager.getQuestionVariations(for: hiragana)
        
        // 選択されたimageNameがそのひらがなの正解選択肢の中にあるかチェック
        return correctItems.contains { $0.imageName == imageName }
    }
    
    func generateChoices(for hiragana: String, count: Int) -> [HiraganaItem] {
        hiraganaDataManager.getRandomChoices(for: hiragana, count: count)
    }
    
    func generateChoicesWithCorrectAnswer(_ correctAnswer: HiraganaItem, count: Int) -> [HiraganaItem] {
        hiraganaDataManager.getRandomChoicesWithCorrectAnswer(correctAnswer, count: count)
    }
    
    func generateQuestionsForLevel(_ level: Int, questionCount: Int) -> [GameQuestion] {
        let levelConfig = hiraganaDataManager.getLevelConfiguration()
        guard let charactersForLevel = levelConfig[level] else { return [] }
        
        var questions: [GameQuestion] = []
        
        // 難易度に応じて選択肢の数を調整
        let choiceCount = getChoiceCountForDifficulty()
        
        // 各文字を最低1回は出題するようにする（新しく増えた行の文字を先頭に並べる。#112）
        let allCharacters = Self.questionCharacterOrder(forLevel: level, characters: charactersForLevel)
        var remainingQuestions = questionCount
        
        // 各文字を最低1回ずつ出題
        for character in allCharacters {
            if remainingQuestions <= 0 { break }
            
            guard let correctAnswer = hiraganaDataManager.getAnswerCandidates(for: character).randomElement() else {
                continue
            }
            
            let choices = generateChoicesWithCorrectAnswer(correctAnswer, count: choiceCount)
            
            let question = GameQuestion(
                hiragana: character,
                choices: choices,
                correctAnswer: correctAnswer
            )
            questions.append(question)
            remainingQuestions -= 1
        }
        
        // 残りの問題数をランダムに埋める
        while remainingQuestions > 0 {
            let randomHiragana = charactersForLevel.randomElement() ?? ""
            
            guard let correctAnswer = hiraganaDataManager.getAnswerCandidates(for: randomHiragana).randomElement() else {
                continue
            }
            
            let choices = generateChoicesWithCorrectAnswer(correctAnswer, count: choiceCount)
            
            let question = GameQuestion(
                hiragana: randomHiragana,
                choices: choices,
                correctAnswer: correctAnswer
            )
            questions.append(question)
            remainingQuestions -= 1
        }
        
        // 最終的に出題順をランダムにし、同じ文字の問題が続かないように並べる（#145）
        return shuffleWithConsecutiveAvoidance(questions)
    }
    
    /// 出題する文字の並び。先頭から問題数ぶん出題される。
    /// レベル 2 から最終レベルの 1 つ前までは、そのレベルで新しく増えた行の文字を先に、既習の行の文字を後ろに並べる
    /// （それぞれの中はシャッフル）。問題数が累積の文字数より少なくても、新しい行の文字が必ず出る（#112）。
    /// レベル 1 と最終レベル（すべてのひらがな）は、全体をシャッフルするだけ
    static func questionCharacterOrder(forLevel level: Int, characters: [String]) -> [String] {
        guard level >= 2, level < HiraganaCatalog.totalLevels else {
            return characters.shuffled()
        }
        let newRowCharacters = HiraganaCatalog.rows[level - 1].characters
        let newCharacters = characters.filter { newRowCharacters.contains($0) }
        let reviewCharacters = characters.filter { !newRowCharacters.contains($0) }
        return newCharacters.shuffled() + reviewCharacters.shuffled()
    }
    
    /// 同じ文字の問題が 2 問続かないように並べる（#145）。比べるのは文字で、絵（imageName）ではない
    private func shuffleWithConsecutiveAvoidance(_ questions: [GameQuestion]) -> [GameQuestion] {
        Self.orderAvoidingConsecutiveRepeats(questions) { $0.hiragana }
    }
    
    /// 同じ `key` の要素が続かないように並べる（#145）。
    /// 1 つずつ、直前と違う key のうち「選んでも残りを続けずに並べられる」ものから無作為に選ぶ。
    /// 同じ key が全体の半分を超えて連続を避けきれないときは、直前と違う key のうち残りがいちばん多いものを選び、続く回数を最小にする
    static func orderAvoidingConsecutiveRepeats<T>(_ items: [T], key: (T) -> String) -> [T] {
        var buckets: [String: [T]] = [:]
        for item in items.shuffled() {
            buckets[key(item), default: []].append(item)
        }
        
        var ordered: [T] = []
        var previous: String?
        while let next = nextKeyAvoidingRepeat(counts: buckets.mapValues(\.count), previous: previous) {
            guard let item = buckets[next]?.popLast() else { break }
            if buckets[next]?.isEmpty == true {
                buckets[next] = nil
            }
            ordered.append(item)
            previous = next
        }
        return ordered
    }
    
    private static func nextKeyAvoidingRepeat(counts: [String: Int], previous: String?) -> String? {
        guard !counts.isEmpty else { return nil }
        let candidates = counts.keys.filter { $0 != previous }
        guard !candidates.isEmpty else { return previous }
        
        let remainingAfterPick = counts.values.reduce(0, +) - 1
        let arrangeable = candidates.filter { canArrangeWithoutRepeat(counts: counts, picking: $0, remaining: remainingAfterPick) }
        if let pick = arrangeable.randomElement() {
            return pick
        }
        let largest = candidates.map { counts[$0] ?? 0 }.max() ?? 0
        return candidates.filter { counts[$0] == largest }.randomElement()
    }
    
    /// `pick` を選んだあと、残り `remaining` 個を「同じ key が続かず、先頭が `pick` でない」形に並べられるか。
    /// 選んだ key は残りの半分（切り捨て）まで、ほかの key は残りの半分（切り上げ）まで
    private static func canArrangeWithoutRepeat(counts: [String: Int], picking pick: String, remaining: Int) -> Bool {
        counts.allSatisfy { key, count in
            key == pick ? count - 1 <= remaining / 2 : count <= (remaining + 1) / 2
        }
    }
    
    private func getChoiceCountForDifficulty() -> Int {
        guard let settings = userSettings else { return 3 }
        
        switch settings.difficulty {
        case .easy:
            return 2 // 2択
        case .normal:
            return 3 // 3択
        case .hard:
            return 4 // 4択
        }
    }
    
    func calculateStars(correctAnswers: Int, totalQuestions: Int) -> Int {
        let accuracy = Double(correctAnswers) / Double(totalQuestions)
        
        // 難易度に応じて必要正解率を調整
        guard let settings = userSettings else {
            return calculateStarsForAccuracy(accuracy, difficulty: .normal)
        }
        
        return calculateStarsForAccuracy(accuracy, difficulty: settings.difficulty)
    }
    
    /// 3 つ星は全問正解。2 つ星・1 つ星は難易度ごとの閾値「以上」で判定する（問題数を増やしても閾値の間を取りこぼさない。#57）
    private func calculateStarsForAccuracy(_ accuracy: Double, difficulty: GameDifficulty) -> Int {
        let thresholds: (twoStars: Double, oneStar: Double)
        switch difficulty {
        case .easy:
            // 簡単モード：より高い正解率が必要
            thresholds = (0.9, 0.8)
        case .normal:
            // 普通モード：標準の基準
            thresholds = (0.8, 0.6)
        case .hard:
            // 難しいモード：少し甘めの基準でボーナス
            thresholds = (0.75, 0.5)
        }

        if accuracy >= 1.0 { return 3 }
        if accuracy >= thresholds.twoStars { return 2 }
        if accuracy >= thresholds.oneStar { return 1 }
        return 0
    }
    
    func calculateGameStats(correctAnswers: Int, totalQuestions: Int, timeTaken: TimeInterval) -> GameStats {
        let accuracy = Double(correctAnswers) / Double(totalQuestions)
        let averageTime = timeTaken / Double(totalQuestions)
        
        return GameStats(
            accuracy: accuracy,
            timeElapsed: timeTaken,
            averageResponseTime: averageTime
        )
    }
    
    func validateAnswer(_ answer: String, for hiragana: String) -> Bool {
        isCorrectAnswer(hiragana: hiragana, imageName: answer)
    }
    
    /// ヒント。正解のカードは毎回変わるので、文字ごとの決まった文ではなく、そのカードの単語から作る（#120）
    func generateHint(forCorrectAnswer item: HiraganaItem) -> String {
        guard let word = hiraganaDataManager.getJapaneseWord(for: item.imageName) else {
            return "ヒントが見つかりません"
        }
        
        let character = item.character
        // 1 文字の言葉（き・て・め など）は「「き」の「き」」と重ねない
        let opening = word == character ? "「\(word)」だよ！" : "「\(word)」の「\(character)」だよ！"
        
        // 「を」「ん」で始まる言葉はないので、文字がどこにあるかを添える
        switch character {
        case "を":
            return opening + "ことばの まんなかに「を」が あるよ。"
        case "ん" where item.imageName == "antenna":
            return opening + "電波をキャッチする細い棒の絵を探してね。"
        case "ん":
            return opening + "ことばの なかに「ん」が あるよ。"
        default:
            return opening
        }
    }
}
