@testable import HiraganaMatchingGame
import Testing

@Suite("ホームのレベルのカード（#74 PR4）")
struct LevelCardModelTests {
    @Test("はじめは、レベル 1 だけが開いていて、おすすめ")
    func freshStart() {
        let cards = LevelCardModel.all(service: LevelProgressionService(forTesting: true))
        #expect(cards.count == 10)
        #expect(cards[0].isUnlocked && cards[0].isRecommended && cards[0].starsNeeded == nil)
        #expect(cards[0].headline == "あ" && cards[0].rowCharacters == "あいうえお")
        #expect(cards[1].isUnlocked == false && cards[1].starsNeeded == 2 && cards[1].headline == "か")
        #expect(cards[9].starsNeeded == 18)
    }

    @Test("ロック中のカードは、あと何こで開くかを持ち、おすすめにはならない")
    func starsNeededShrinks() {
        let service = LevelProgressionService(forTesting: true)
        service.completeLevel(1, earnedStars: 3)
        let cards = LevelCardModel.all(service: service)
        #expect(cards[1].isUnlocked && cards[1].isRecommended)
        #expect(cards[2].starsNeeded == 1)
        #expect(cards[2].isRecommended == false)
        #expect(cards[0].stars == 3)
    }

    @Test("レベル 10 の大きな文字は「わ」")
    func levelTenShowsWa() {
        let card = LevelCardModel.make(level: 10, service: LevelProgressionService(forTesting: true))
        #expect(card.headline == "わ")
        #expect(card.rowCharacters == "わをん")
    }

    @Test("解放済みなら「あと N こ」は出ない")
    func noStarsNeededWhenUnlocked() {
        let service = LevelProgressionService(forTesting: true)
        for level in 1 ... 9 {
            service.completeLevel(level, earnedStars: 3)
        }
        let cards = LevelCardModel.all(service: service)
        #expect(cards.allSatisfy { $0.isUnlocked })
        #expect(cards.allSatisfy { $0.starsNeeded == nil })
    }

    @Test("読み上げ文は AccessibilityText.levelButton と同じ")
    func accessibilityLabelMatches() {
        let card = LevelCardModel.make(level: 4, service: LevelProgressionService(forTesting: true))
        #expect(card.accessibilityLabel == "レベル 4、た行をおぼえよう、ロック中、スター あと 6こで ひらく")
    }

    @Test("メニューは コレクション・実績・設定 の順")
    func menuOrder() {
        #expect(HomeMenuItem.allCases.map(\.title) == ["コレクション", "実績", "設定"])
    }
}
