import Foundation

/// 1〜99 の数を漢数字で書く（保護者ゲートの問題用。#113）
/// 「十二」「二十」「九十九」の形で、十の位が 1 のときは「一十」と書かない
enum KanjiNumeral {
    private static let digits = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]

    static func string(for number: Int) -> String? {
        guard (1 ... 99).contains(number) else { return nil }
        let tens = number / 10
        let ones = number % 10
        let tensPart: String
        switch tens {
        case 0:
            tensPart = ""
        case 1:
            tensPart = "十"
        default:
            tensPart = digits[tens] + "十"
        }
        return tensPart + digits[ones]
    }
}
