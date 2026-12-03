@testable import HiraganaMatchingGame
import Testing

@Suite("漢数字 (#113)")
struct KanjiNumeralTests {
    @Test("代表の数")
    func samples() {
        #expect(KanjiNumeral.string(for: 1) == "一")
        #expect(KanjiNumeral.string(for: 9) == "九")
        #expect(KanjiNumeral.string(for: 10) == "十")
        #expect(KanjiNumeral.string(for: 11) == "十一")
        #expect(KanjiNumeral.string(for: 12) == "十二")
        #expect(KanjiNumeral.string(for: 20) == "二十")
        #expect(KanjiNumeral.string(for: 28) == "二十八")
        #expect(KanjiNumeral.string(for: 90) == "九十")
        #expect(KanjiNumeral.string(for: 99) == "九十九")
    }

    @Test("1〜99 の全件が、十の位・一の位の規則どおり")
    func allNumbers() {
        let digits = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
        for number in 1 ... 99 {
            let tens = number / 10
            let ones = number % 10
            let tensPart = tens == 0 ? "" : (tens == 1 ? "十" : digits[tens] + "十")
            #expect(KanjiNumeral.string(for: number) == tensPart + digits[ones], "number=\(number)")
        }
    }

    @Test("範囲の外は nil")
    func outOfRange() {
        #expect(KanjiNumeral.string(for: 0) == nil)
        #expect(KanjiNumeral.string(for: 100) == nil)
        #expect(KanjiNumeral.string(for: -1) == nil)
    }
}
