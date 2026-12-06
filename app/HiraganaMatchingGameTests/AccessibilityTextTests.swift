@testable import HiraganaMatchingGame
import Testing

@Suite("VoiceOver の読み上げ文 (#34)")
struct AccessibilityTextTests {
    @Test("ロック中のレベルは、あと何こで開くかも読む（#74 PR4）")
    func lockedLevelWithStarsNeeded() {
        let label = AccessibilityText.levelButton(
            level: 4, title: "た行をおぼえよう", stars: 0, isUnlocked: false, isRecommended: false, starsNeeded: 3
        )
        #expect(label == "レベル 4、た行をおぼえよう、ロック中、スター あと 3こで ひらく")
    }

    @Test("ホームの文言（#74 PR4）")
    func homeTexts() {
        #expect(AccessibilityText.homeGreeting == "どれで あそぶ？")
        #expect(AccessibilityText.homeRecommended == "おすすめ")
        #expect(AccessibilityText.homeTotalStars(5) == "スター 5こ")
    }

    @Test("チュートリアルの文言（#74 PR3）")
    func tutorialTexts() {
        #expect(AccessibilityText.tutorialQuestion == "「あ」は どれかな？")
        #expect(AccessibilityText.tutorialRetry == "おしいね！ もういちど")
        #expect(AccessibilityText.tutorialPraise == "できたね！")
        #expect(AccessibilityText.tutorialPlay == "あそぶ")
        #expect(AccessibilityText.tutorialClose == "とじる")
        #expect(AccessibilityText.tutorialReplay == "もういちど きく")
        #expect(AccessibilityText.tutorialDismiss == "チュートリアルを とじる")
    }

    @Test("起動画面のもっちーは名前を読む (#74)")
    func launchMocchi() {
        #expect(AccessibilityText.launchMocchi == "もっちー")
    }

    @Test("スターは獲得数と最大数を読む")
    func stars() {
        #expect(AccessibilityText.stars(0) == "スター 0こ（3こ中）")
        #expect(AccessibilityText.stars(2) == "スター 2こ（3こ中）")
        #expect(AccessibilityText.stars(3) == "スター 3こ（3こ中）")
    }

    @Test("解放済みのレベルは番号・見出し・スターを 1 つの文で読む")
    func unlockedLevel() {
        let label = AccessibilityText.levelButton(
            level: 1, title: "はじめのいっぽ", stars: 2, isUnlocked: true, isRecommended: false
        )
        #expect(label == "レベル 1、はじめのいっぽ、スター 2こ（3こ中）")
    }

    @Test("おすすめのレベルは末尾に「おすすめ」を付ける")
    func recommendedLevel() {
        let label = AccessibilityText.levelButton(
            level: 3, title: "さ行", stars: 0, isUnlocked: true, isRecommended: true
        )
        #expect(label == "レベル 3、さ行、スター 0こ（3こ中）、おすすめ")
    }

    @Test("ロック中のレベルはスターの代わりに「ロック中」と読み、おすすめは付けない")
    func lockedLevel() {
        let label = AccessibilityText.levelButton(
            level: 4, title: "た行", stars: 0, isUnlocked: false, isRecommended: true
        )
        #expect(label == "レベル 4、た行、ロック中")
    }

    @Test("答えの選択肢は絵の読みで読む")
    func answerChoice() {
        #expect(AccessibilityText.answerChoice(reading: "あり") == "ありの絵")
    }

    @Test("保護者ゲートの問題は漢数字で「十二 たす 七 は？」の形 (#113)")
    func parentalGateQuestion() {
        #expect(AccessibilityText.parentalGateQuestion(lhs: 12, rhs: 7) == "十二 たす 七 は？")
        #expect(AccessibilityText.parentalGateQuestion(lhs: 19, rhs: 9) == "十九 たす 九 は？")
    }

    @Test("保護者ゲートのロック中の文 (#143)")
    func parentalGateLocked() {
        #expect(AccessibilityText.parentalGateLocked(seconds: 30) == "まちがいが つづいたので、30 びょう まってね")
        #expect(AccessibilityText.parentalGateLocked(seconds: 1) == "まちがいが つづいたので、1 びょう まってね")
    }

    @Test("保護者ゲートの入力欄は「こたえ」と読む (#143)")
    func parentalGateAnswerLabel() {
        #expect(AccessibilityText.parentalGateAnswerLabel == "こたえ")
    }
}
