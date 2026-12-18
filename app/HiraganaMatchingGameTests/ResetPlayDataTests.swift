@testable import HiraganaMatchingGame
import SwiftData
import Testing

/// 「プレイデータをリセット」の後、ホームに戻ったときに前の星が残らないこと（#174）。
///
/// リセットは SwiftData の `GameProgress` を全部消す。ホームの ViewModel はメモリに前の星を持ったままなので、
/// 読み直すときに記録が 0 件なら、メモリの星ではなく初期状態から記録を作り直す必要がある。
/// `SettingsViewModel.resetPlayData()` は `UserDefaults.standard` の実績・統計も消し、並行する他のテストを巻き込むため、
/// ここでは SwiftData の削除だけを同じ手順で行う。
@Suite("プレイデータのリセット")
struct ResetPlayDataTests {
    /// ModelContainer を手放すと mainContext が使えなくなり、fetch で落ちる。テストの間はコンテナも持っておく
    @MainActor
    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([GameProgress.self, GameLevel.self, UserSettings.self, Character.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    @MainActor
    private func deleteAllGameProgress(in context: ModelContext) throws {
        for entity in try context.fetch(FetchDescriptor<GameProgress>()) {
            context.delete(entity)
        }
        try context.save()
    }

    @MainActor
    @Test("記録が消えた後に読み直すと、メモリに残っていた星を書き戻さず初期状態になる")
    func reloadAfterResetStartsFromScratch() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { withExtendedLifetime(container) {} }
        let viewModel = LevelSelectionViewModel(levelProgressionService: LevelProgressionService(forTesting: true))
        viewModel.loadProgress(from: context)
        viewModel.completeLevel(1, stars: 3)
        #expect(viewModel.getTotalStars() == 3)
        #expect(viewModel.isLevelUnlocked(2))

        try deleteAllGameProgress(in: context)
        viewModel.loadProgress(from: context)

        #expect(viewModel.getTotalStars() == 0)
        #expect(viewModel.getStarsForLevel(1) == 0)
        #expect(!viewModel.isLevelUnlocked(2))
        let saved = try context.fetch(FetchDescriptor<GameProgress>())
        #expect(saved.count == 1)
        #expect(saved.first?.totalStars == 0)
    }

    @MainActor
    @Test("読み直す前にゲームを終えた星は、記録が無くても失わない")
    func saveWithoutLoadKeepsEarnedStars() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { withExtendedLifetime(container) {} }
        let viewModel = LevelSelectionViewModel(levelProgressionService: LevelProgressionService(forTesting: true))
        viewModel.loadProgress(from: context)
        try deleteAllGameProgress(in: context)
        viewModel.gameProgress = nil

        // saveProgress() 側の新規作成は、いま持っている星を記録する（リセットの直しで巻き込まない）
        viewModel.completeLevel(1, stars: 2)

        let saved = try context.fetch(FetchDescriptor<GameProgress>())
        #expect(saved.first?.totalStars == 2)
    }
}
