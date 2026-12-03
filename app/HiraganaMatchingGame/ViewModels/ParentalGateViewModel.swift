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
    /// 続けてこの回数まちがえるとロックする（PO 判断 2026-12-03、#143）
    static let maxConsecutiveWrong = 3
    static let lockDuration: TimeInterval = 30
    /// 最後のまちがいからこの時間がたったら、回数を数え直す（「続けて」をその場で続けた回数と読む。#143 の最終レビュー）
    static let wrongCountResetInterval: TimeInterval = 10 * 60
    private static let maxProblemRetries = 10

    private(set) var problem: ParentalGateProblem
    private(set) var input = ""
    private(set) var showsWrongMessage = false

    private let audioService: AudioService
    private let lockStore: ParentalGateLockStore
    private let now: () -> Date
    private let makeOperands: () -> (Int, Int)

    init(
        audioService: AudioService,
        lockStore: ParentalGateLockStore = ParentalGateLockStore(),
        now: @escaping () -> Date = Date.init,
        makeOperands: @escaping () -> (Int, Int) = ParentalGateViewModel.randomOperands
    ) {
        self.audioService = audioService
        self.lockStore = lockStore
        self.now = now
        self.makeOperands = makeOperands
        let (lhs, rhs) = makeOperands()
        problem = ParentalGateProblem(lhs: lhs, rhs: rhs)
    }

    /// 十一〜十九 たす 二〜九（答えは 13〜28 の 2 けた）
    static func randomOperands() -> (Int, Int) {
        (Int.random(in: 11 ... 19), Int.random(in: 2 ... 9))
    }

    var isLocked: Bool {
        remainingLockSeconds() > 0
    }

    /// ロックの残りの秒数（切り上げ）。ロックなし・明けたら 0。時計を戻されても最長 `lockDuration`
    func remainingLockSeconds() -> Int {
        guard var lockedUntil = lockStore.lockedUntil else { return 0 }
        let current = now()
        if lockedUntil.timeIntervalSince(current) > Self.lockDuration {
            // 時計を戻されたときは、終わりの時刻そのものを今から 30 秒後に引き寄せる（表示だけ 30 にしない）
            lockedUntil = current.addingTimeInterval(Self.lockDuration)
            lockStore.lockedUntil = lockedUntil
        }
        let remaining = lockedUntil.timeIntervalSince(current)
        guard remaining > 0 else {
            lockStore.lockedUntil = nil
            return 0
        }
        return Int(remaining.rounded(.up))
    }

    func tapDigit(_ digit: Int) {
        guard !isLocked, (0 ... 9).contains(digit), input.count < Self.maxDigits else { return }
        input += String(digit)
        showsWrongMessage = false
    }

    func deleteDigit() {
        guard !input.isEmpty else { return }
        input.removeLast()
        showsWrongMessage = false
    }

    /// 正解なら true。まちがいは回数を数え、入力を空にし、前と違う式に替えて false。空・ロック中なら何もせず false
    func submit() -> Bool {
        guard !isLocked, let value = Int(input) else { return false }
        if value == problem.answer {
            lockStore.consecutiveWrongCount = 0
            audioService.stopSpeaking()
            return true
        }
        recordWrong()
        input = ""
        // ロックがかかったら、明けたあとに 3 回目の「ちがいます」を出さない
        showsWrongMessage = !isLocked
        problem = nextProblem(differentFrom: problem)
        return false
    }

    /// まちがえたときに VoiceOver で読む文。ロックがかかったらロックの文
    func wrongAnnouncement() -> String {
        isLocked ? AccessibilityText.parentalGateLocked(seconds: remainingLockSeconds()) : AccessibilityText.parentalGateWrong
    }

    func announce() async {
        await audioService.speakText(AccessibilityText.parentalGatePrompt, slowly: false)
    }

    private func recordWrong() {
        let current = now()
        var previous = lockStore.consecutiveWrongCount
        if let lastWrongAt = lockStore.lastWrongAt,
           current.timeIntervalSince(lastWrongAt) > Self.wrongCountResetInterval {
            previous = 0
        }
        lockStore.lastWrongAt = current
        let count = previous + 1
        if count >= Self.maxConsecutiveWrong {
            lockStore.consecutiveWrongCount = 0
            lockStore.lockedUntil = current.addingTimeInterval(Self.lockDuration)
        } else {
            lockStore.consecutiveWrongCount = count
        }
    }

    /// 前と違う式を最大 `maxProblemRetries` 回まで選び直す。乱数が同じ組しか返さなくても止まらない
    private func nextProblem(differentFrom current: ParentalGateProblem) -> ParentalGateProblem {
        var candidate = current
        for _ in 0 ..< Self.maxProblemRetries where candidate == current {
            let (lhs, rhs) = makeOperands()
            candidate = ParentalGateProblem(lhs: lhs, rhs: rhs)
        }
        return candidate
    }
}
