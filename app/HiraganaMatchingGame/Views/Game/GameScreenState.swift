import SwiftUI

/// ゲーム画面の場面（#74 PR5）。View から切り離してテストで確かめる
enum GamePhase: Equatable {
    /// 問題に答えるところ
    case asking
    /// まちがえて、問題を残したまま正解を見せているところ（#82）
    case revealing
    /// 正解して、ほめているところ
    case praising
    /// ゲームが終わったところ。時間切れで終わったときも、答えの表示に関係なくここになる（#141）
    case finished

    static func make(showFeedback: Bool, lastAnswerCorrect: Bool, isGameCompleted: Bool) -> GamePhase {
        if isGameCompleted {
            return .finished
        }
        guard showFeedback else { return .asking }
        return lastAnswerCorrect ? .praising : .revealing
    }
}

/// もっちーの表情と吹き出しの文（#74 PR5）
struct GameMocchiLine: Equatable {
    let expression: MocchiExpression
    let text: String

    /// 終わったあとは終了画面が出すので nil
    static func make(phase: GamePhase, currentHiragana: String, isHintShown: Bool) -> GameMocchiLine? {
        switch phase {
        case .asking:
            GameMocchiLine(expression: isHintShown ? .think : .normal, text: AccessibilityText.gameQuestion(currentHiragana))
        case .revealing:
            GameMocchiLine(expression: .cheer, text: AccessibilityText.gameReveal)
        case .praising:
            GameMocchiLine(expression: .happy, text: AccessibilityText.gamePraise)
        case .finished:
            nil
        }
    }
}

/// ゲーム画面の並べ方（#74 PR5）
enum GameLayout {
    /// カードと選択肢を横に並べるか。iPhone の横向き（高さが compact で、幅 > 高さ）だけ。
    /// 前の判定（幅が regular かつ高さが compact）は大きい iPhone の横向きにしか当たらず、
    /// SE の横向き（幅も compact）は縦の並べ方のままで、選択肢が下の帯の裏に隠れた。
    /// iPad の横向きは高さが regular なので、今までの並べ方のまま
    static func isWide(width: CGFloat, height: CGFloat, verticalSizeClass: UserInterfaceSizeClass?) -> Bool {
        verticalSizeClass == .compact && width > height
    }
}
