import Foundation

/// VoiceOver の読み上げ文。View から切り離してテストで文言を確かめる (#34)
enum AccessibilityText {
    static let back = "戻る"
    static let closeHint = "ヒントを閉じる"
    /// 起動画面のもっちー（#74）
    static let launchMocchi = "もっちー"

    static func stars(_ earned: Int, total: Int = 3) -> String {
        "スター \(earned)こ（\(total)こ中）"
    }

    static func levelButton(level: Int, title: String, stars: Int, isUnlocked: Bool, isRecommended: Bool) -> String {
        var parts = ["レベル \(level)", title]
        if isUnlocked {
            parts.append(self.stars(stars))
            if isRecommended {
                parts.append("おすすめ")
            }
        } else {
            parts.append("ロック中")
        }
        return parts.joined(separator: "、")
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
