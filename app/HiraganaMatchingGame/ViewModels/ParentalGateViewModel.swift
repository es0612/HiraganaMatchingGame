import Foundation

/// 保護者ゲートの 1 問（#113）
struct ParentalGateProblem: Equatable {
    let lhs: Int
    let rhs: Int

    var answer: Int {
        lhs + rhs
    }
}

/// 保護者ゲート（漢数字のたし算）の問題・入力・判定（#113）
/// 設定を開くたびに作り直す（通ったことを覚えない）
@Observable
final class ParentalGateViewModel {
    private static let maxDigits = 2

    private(set) var problem: ParentalGateProblem
    private(set) var input = ""
    private(set) var showsWrongMessage = false

    private let audioService: AudioService
    private let makeOperands: () -> (Int, Int)

    init(
        audioService: AudioService,
        makeOperands: @escaping () -> (Int, Int) = ParentalGateViewModel.randomOperands
    ) {
        self.audioService = audioService
        self.makeOperands = makeOperands
        let (lhs, rhs) = makeOperands()
        problem = ParentalGateProblem(lhs: lhs, rhs: rhs)
    }

    /// 十一〜十九 たす 二〜九（答えは 13〜28 の 2 けた）
    static func randomOperands() -> (Int, Int) {
        (Int.random(in: 11 ... 19), Int.random(in: 2 ... 9))
    }

    func tapDigit(_ digit: Int) {
        guard (0 ... 9).contains(digit), input.count < Self.maxDigits else { return }
        input += String(digit)
    }

    func deleteDigit() {
        guard !input.isEmpty else { return }
        input.removeLast()
    }

    /// 正解なら true。まちがいは入力を空にし、前と違う式に替えて false。空なら何もせず false
    func submit() -> Bool {
        guard let value = Int(input) else { return false }
        if value == problem.answer {
            return true
        }
        input = ""
        showsWrongMessage = true
        problem = nextProblem(differentFrom: problem)
        return false
    }

    func announce() async {
        await audioService.speakText(AccessibilityText.parentalGatePrompt, slowly: false)
    }

    private func nextProblem(differentFrom current: ParentalGateProblem) -> ParentalGateProblem {
        var candidate = current
        while candidate == current {
            let (lhs, rhs) = makeOperands()
            candidate = ParentalGateProblem(lhs: lhs, rhs: rhs)
        }
        return candidate
    }
}
