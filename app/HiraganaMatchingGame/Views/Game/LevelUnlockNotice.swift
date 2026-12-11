import Foundation

/// 新しいレベルが開いた知らせを、どのレベルで出すか（#164）。
/// レベルは星の合計で開くので、前のレベルをやり直して星が増えると、遊んだレベルの次ではないレベルが開くことがある
enum LevelUnlockNotice {
    /// 今開いているレベルの集合
    static func unlockedLevels(in service: LevelProgressionService) -> Set<Int> {
        Set((1 ... max(1, service.getTotalLevels())).filter { service.isLevelUnlocked($0) })
    }

    /// ゲームの前は閉じていて、今は開いているレベルのうち、知らせるレベル。
    /// 1 回で 2 つ以上開いたときは、小さいほうを知らせる（PO 判断 2026-12-11）。
    /// ゲームの前の記録がない（`before` が nil）ときと、新しく開いたレベルがないときは nil
    static func level(before: Set<Int>?, after: Set<Int>) -> Int? {
        guard let before else { return nil }
        return after.subtracting(before).min()
    }
}
