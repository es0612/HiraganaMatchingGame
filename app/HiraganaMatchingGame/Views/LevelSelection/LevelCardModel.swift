import Foundation

/// ホームのレベルのカード 1 枚に出す中身（#74 PR4）。
/// ロック中でも、何の文字が開くか（行の文字）と、あと何こで開くかが分かるようにする
struct LevelCardModel: Equatable, Identifiable {
    var id: Int {
        level
    }

    let level: Int
    /// 行の 1 文字目。レベル 2 → "か"、レベル 10 → "わ"
    let headline: String
    /// 行の文字を並べたもの（"かきくけこ"）
    let rowCharacters: String
    let isUnlocked: Bool
    /// 取ったスター（0...3）
    let stars: Int
    /// ロック中だけ。あと何こスターを取れば開くか（1 以上）。解放済みは nil
    let starsNeeded: Int?
    /// 解放済みで、次に遊ぶとよいレベルのときだけ true
    let isRecommended: Bool
    let accessibilityLabel: String

    static func make(level: Int, service: LevelProgressionService) -> LevelCardModel {
        let configuration = service.getLevelConfiguration(level)
        let characters = HiraganaCatalog.rows[level - 1].characters
        let isUnlocked = service.isLevelUnlocked(level)
        let stars = service.getStarsForLevel(level)
        let starsNeeded = isUnlocked ? nil : max(configuration.requiredStars - service.getTotalStars(), 1)
        let isRecommended = isUnlocked && service.getRecommendedNextLevel() == level
        return LevelCardModel(
            level: level,
            headline: characters.first ?? "",
            rowCharacters: characters.joined(),
            isUnlocked: isUnlocked,
            stars: stars,
            starsNeeded: starsNeeded,
            isRecommended: isRecommended,
            accessibilityLabel: AccessibilityText.levelButton(
                level: level,
                title: configuration.title,
                stars: stars,
                isUnlocked: isUnlocked,
                isRecommended: isRecommended,
                starsNeeded: starsNeeded
            )
        )
    }

    static func all(service: LevelProgressionService) -> [LevelCardModel] {
        (1 ... service.getTotalLevels()).map { make(level: $0, service: service) }
    }
}

/// ホームの下に固定したメニューの帯のボタン（#74 PR4）。名前は UI テストが探すので変えない
enum HomeMenuItem: CaseIterable, Identifiable {
    case collection
    case achievements
    case settings

    var id: Self {
        self
    }

    var title: String {
        switch self {
        case .collection: "コレクション"
        case .achievements: "実績"
        case .settings: "設定"
        }
    }

    var systemImage: String {
        switch self {
        case .collection: "square.grid.2x2.fill"
        case .achievements: "trophy.fill"
        case .settings: "gearshape.fill"
        }
    }
}
