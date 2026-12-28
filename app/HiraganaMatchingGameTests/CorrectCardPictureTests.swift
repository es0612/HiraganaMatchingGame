@testable import HiraganaMatchingGame
import Testing

/// 代表のカード（各文字の最初の 1 枚。コレクションに出る）の絵が、単語と合っているかを守る (#128)。
/// 出題の正解は、代表のカードに限らず毎回選ぶ（#120。`AnswerCardSelectionTests`）。
@Suite("代表のカードの絵と単語 (#128)")
struct CorrectCardPictureTests {
    private let repository = HiraganaItemRepository.shared

    private func correctCard(_ character: String) -> (word: String, emoji: String) {
        let item = repository.getItem(for: character)
        let imageName = item?.imageName ?? ""
        return (
            WordMappingRepository.shared.getJapaneseWord(for: imageName) ?? "",
            EmojiRepository.shared.getEmojiForImageName(imageName)
        )
    }

    @Test(
        "絵と合わなかった文字は、合うカードを代表にしている",
        arguments: [
            ("こ", "こおり", "🧊"),
            ("せ", "せっけん", "🧼"),
            ("そ", "そっくす", "🧦"),
            ("つ", "つり", "🎣"),
            ("ぬ", "ぬいぐるみ", "🧸"),
            ("る", "るびー", "💎"),
            ("れ", "れもん", "🍋")
        ]
    )
    func fixedCharactersUseMatchingPicture(character: String, word: String, emoji: String) {
        let card = correctCard(character)
        #expect(card.word == word)
        #expect(card.emoji == emoji)
    }

    @Test("文字どうしで、代表のカードの絵文字が重ならない")
    func correctCardEmojisAreUnique() {
        var seen: [String: String] = [:]
        var duplicates: [String] = []
        for character in repository.getAllCharacters() {
            let emoji = correctCard(character).emoji
            if let other = seen[emoji] {
                duplicates.append("\(other)/\(character) \(emoji)")
            }
            seen[emoji] = character
        }
        #expect(duplicates.isEmpty, "\(duplicates)")
    }

    @Test(
        "どの文字でも、代表の単語（コレクションに出る）は最初の 1 枚の単語 (#182)",
        arguments: HiraganaCatalog.allCharacters
    )
    func readingUsesFirstCardWord(character: String) {
        let word = correctCard(character).word
        #expect(!word.isEmpty)
        #expect(repository.getReadingForCharacter(character) == word)
    }

    @Test("「る」だけで単語にならないカードは無い")
    func noBareRuCard() {
        let words = repository.getAllHiraganaData()
            .filter { $0.character == "る" }
            .compactMap { WordMappingRepository.shared.getJapaneseWord(for: $0.imageName) }
        #expect(!words.contains("る"))
        #expect(words.count >= 3)
    }
}
