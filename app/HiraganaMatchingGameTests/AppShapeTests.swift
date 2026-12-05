@testable import HiraganaMatchingGame
import Testing

/// 角丸の共通定義（#74）
struct AppShapeTests {
    @Test("角丸は大・中・小の 3 段階で、大きい順に並ぶ")
    func radiiAreThreeDescendingSteps() {
        #expect(AppRadius.large == 28)
        #expect(AppRadius.medium == 18)
        #expect(AppRadius.small == 12)
        #expect(AppRadius.large > AppRadius.medium && AppRadius.medium > AppRadius.small)
    }
}
