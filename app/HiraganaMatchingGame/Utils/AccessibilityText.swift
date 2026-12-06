import Foundation

/// VoiceOver の読み上げ文。View から切り離してテストで文言を確かめる (#34)
enum AccessibilityText {
    static let back = "戻る"
    static let closeHint = "ヒントを閉じる"
    /// 起動画面のもっちー（#74）
    static let launchMocchi = "もっちー"
    /// チュートリアルのもっちーの吹き出し（#74 PR3。画面に出し、読み上げる）
    static let tutorialQuestion = "「あ」は どれかな？"
    static let tutorialRetry = "おしいね！ もういちど"
    static let tutorialPraise = "できたね！"
    /// チュートリアルの終わりのボタン（初回はゲームに入る／設定から開いたときは閉じる）
    static let tutorialPlay = "あそぶ"
    static let tutorialClose = "とじる"
    /// 吹き出しをもう一度読むボタン・閉じるボタンの読み上げ
    static let tutorialReplay = "もういちど きく"
    static let tutorialDismiss = "チュートリアルを とじる"

    static func stars(_ earned: Int, total: Int = 3) -> String {
        "スター \(earned)こ（\(total)こ中）"
    }

    /// `starsNeeded` はロック中のレベルが開くまでのスターの数（#74 PR4）。nil なら読まない
    static func levelButton(
        level: Int,
        title: String,
        stars: Int,
        isUnlocked: Bool,
        isRecommended: Bool,
        starsNeeded: Int? = nil
    ) -> String {
        var parts = ["レベル \(level)", title]
        if isUnlocked {
            parts.append(self.stars(stars))
            if isRecommended {
                parts.append(homeRecommended)
            }
        } else {
            parts.append("ロック中")
            if let starsNeeded {
                parts.append("スター あと \(starsNeeded)こで ひらく")
            }
        }
        return parts.joined(separator: "、")
    }

    // MARK: - ホーム (#74 PR4)

    static let homeGreeting = "どれで あそぶ？"
    static let homeRecommended = "おすすめ"

    static func homeTotalStars(_ count: Int) -> String {
        "スター \(count)こ"
    }

    // MARK: - ゲーム (#74 PR5)

    /// 出題のもっちーの吹き出し。チュートリアルと同じ話し方にする
    static func gameQuestion(_ hiragana: String) -> String {
        "「\(hiragana)」は どれかな？"
    }

    static let gamePraise = "できたね！"
    static let gameReveal = "おしいね！ こたえは これだよ"

    /// 終了画面の結果の文。子どもに伝わりにくい ％ は使わない
    static func gameResult(score: Int, total: Int) -> String {
        "\(total)もんの うち \(score)もん せいかい"
    }

    static let gameNextLevel = "つぎの レベル"
    static let gameRetry = "もういちど"
    static let gameBack = "もどる"

    /// 新しいレベルが開いたときの知らせ
    static let gameUnlockTitle = "あたらしい レベルが ひらいたよ！"
    static let gameUnlockClose = "とじる"

    static func gameUnlockMessage(level: Int) -> String {
        "レベル \(level)で あそべるよ"
    }

    static func answerChoice(reading: String) -> String {
        "\(reading)の絵"
    }

    /// 間違えたときに印を付けた選択肢の読み方（#82）
    static func answerChoice(reading: String, mark: AnswerChoiceMark) -> String {
        switch mark {
        case .correct:
            "\(reading)の絵、こたえ"
        case .wrongSelection:
            "\(reading)の絵、えらんだ絵"
        case .none, .dimmed:
            answerChoice(reading: reading)
        }
    }

    // MARK: - 保護者ゲート (#113)

    static let parentalGatePrompt = "おうちのひとを よんでね"
    static let parentalGateWrong = "ちがいます。べつの もんだいです"
    static let parentalGateDelete = "消す"
    static let parentalGateSubmit = "OK"
    static let parentalGateAnswerLabel = "こたえ"

    /// 3 回続けてまちがえたときの文（#143）
    static func parentalGateLocked(seconds: Int) -> String {
        "まちがいが つづいたので、\(seconds) びょう まってね"
    }

    /// 子どもが読めないように、数は漢数字で書く（「十二 たす 七 は？」）
    static func parentalGateQuestion(lhs: Int, rhs: Int) -> String {
        let left = KanjiNumeral.string(for: lhs) ?? String(lhs)
        let right = KanjiNumeral.string(for: rhs) ?? String(rhs)
        return "\(left) たす \(right) は？"
    }
}
