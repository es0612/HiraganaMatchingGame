import Foundation
import Observation
import UIKit

/// チュートリアルの場面（#74 PR3）
enum TutorialPhase: Equatable {
    /// もっちーが「あ」を出題している
    case question
    /// まちがえた後。もう一度選べる
    case retry
    /// 正解した後。終わりのボタンを出す
    case praise
}

/// 練習の 1 問の選択肢。絵文字と言葉は、本番と同じリポジトリから引く
struct TutorialChoice: Identifiable, Equatable {
    /// 画像名（EmojiRepository・WordMappingRepository のキー）
    let id: String
    let emoji: String
    let word: String
    let isCorrect: Bool
}

/// もっちーと一緒に解く練習の 1 問（#74 PR3）。
/// 星・進み具合・コレクション・実績には触らない（AudioService しか持たないことが、その担保）
@Observable
final class TutorialViewModel {
    static let practiceCharacter = "あ"
    /// 並べる順のまま出す（正解が真ん中）
    static let choiceImageNames = ["cat", "ant", "watermelon"]
    static let correctImageName = "ant"
    /// 物差し①で数える、1 問目に答えるまでに読む文（設計書 6 章。30 字以下）
    static var explanationTexts: [String] {
        [
            AccessibilityText.tutorialQuestion,
            AccessibilityText.tutorialRetry,
            AccessibilityText.tutorialPraise,
            AccessibilityText.tutorialPlay
        ]
    }

    private(set) var phase: TutorialPhase = .question
    let choices: [TutorialChoice]

    private let audioService: AudioService
    private let isVoiceOverRunning: () -> Bool

    init(
        audioService: AudioService,
        isVoiceOverRunning: @escaping () -> Bool = { UIAccessibility.isVoiceOverRunning }
    ) {
        self.audioService = audioService
        self.isVoiceOverRunning = isVoiceOverRunning
        choices = Self.choiceImageNames.map { imageName in
            TutorialChoice(
                id: imageName,
                emoji: EmojiRepository.shared.getEmojiForImageName(imageName),
                word: WordMappingRepository.shared.getJapaneseWord(for: imageName) ?? "",
                isCorrect: imageName == Self.correctImageName
            )
        }
    }

    var bubbleText: String {
        switch phase {
        case .question: AccessibilityText.tutorialQuestion
        case .retry: AccessibilityText.tutorialRetry
        case .praise: AccessibilityText.tutorialPraise
        }
    }

    var expression: MocchiExpression {
        switch phase {
        case .question: .normal
        case .retry: .cheer
        case .praise: .happy
        }
    }

    /// 選択肢をタップしたとき。ほめた後は何もしない
    func choose(_ choice: TutorialChoice) async {
        guard select(choice) else { return }
        await speakBubble()
    }

    /// 場面だけを待たずにその場で変える。受け付けたら true（ほめた後は false）。
    /// View はタップの処理の中でこれを呼び、読み上げだけを Task に回す。
    /// 場面の確認と変更の間に待ちを挟まないので、同じ瞬間の 2 回のタップでも 2 回目は受け付けない
    func select(_ choice: TutorialChoice) -> Bool {
        guard phase != .praise else { return false }
        phase = choice.isCorrect ? .praise : .retry
        return true
    }

    /// 画面を開いたとき。VoiceOver がオンなら、VoiceOver の読み上げと重ならないように読まない
    func announce() async {
        guard !isVoiceOverRunning() else { return }
        await speakBubble()
    }

    /// 「もういちど きく」ボタン。いつも読む
    func replay() async {
        await speakBubble()
    }

    private func speakBubble() async {
        await audioService.speakText(bubbleText, slowly: false)
    }
}
