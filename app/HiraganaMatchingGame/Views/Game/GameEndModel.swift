import Foundation

/// 終了画面の中身（#74 PR5）。View から切り離してテストで確かめる
struct GameEndModel: Equatable {
    let headline: String
    let expression: MocchiExpression
    let earnedStars: Int
    let resultText: String
    /// 「つぎの レベル」で進む先。次のレベルが開いていないとき・最後のレベルでは nil
    let nextLevel: Int?
    let accessibilitySummary: String

    /// 最後の 1 問の正誤ではなく、星の数で見出しを決める（PO 判断 2026-11-28、#129）
    static func headline(earnedStars: Int) -> String {
        if earnedStars >= 3 {
            return "すごい！ ぜんぶ せいかい！"
        }
        if earnedStars >= 1 {
            return "よく できたね！"
        }
        return "さいごまで がんばったね！"
    }

    static func make(level: Int, score: Int, totalQuestions: Int, earnedStars: Int, service: LevelProgressionService) -> GameEndModel {
        let headline = headline(earnedStars: earnedStars)
        let resultText = AccessibilityText.gameResult(score: score, total: totalQuestions)
        // 今回の星の数ではなく、次のレベルが開いているかで決める（記録は最高の星で残るので、前の記録で開いていることがある）
        let next = level + 1
        let nextLevel = level < service.getTotalLevels() && service.isLevelUnlocked(next) ? next : nil
        return GameEndModel(
            headline: headline,
            expression: earnedStars >= 1 ? .happy : .cheer,
            earnedStars: earnedStars,
            resultText: resultText,
            nextLevel: nextLevel,
            accessibilitySummary: [headline, AccessibilityText.stars(earnedStars), resultText].joined(separator: "、")
        )
    }
}
