import Foundation

/// 回答のあと、次の問題へ進むまでの待ち方（#82）
enum FeedbackTiming {
    /// 間違えたときに読み上げの完了を待つ最長の時間。声が出ない・終わらないときに止まらないため
    static let maxRevealDuration: TimeInterval = 5.0

    /// operation が終わるか、limit 秒経つまで待つ。
    /// 読み上げの完了待ちは途中で打ち切れない作りなので、別の Task で走らせて終わりだけを見る。
    /// `clock` はテストで偽の時計に差し替えるためのもので、アプリでは既定の本物の時計を使う（#124）
    static func wait(atMost limit: TimeInterval, clock: WaitClock = .system, for operation: @escaping () async -> Void) async {
        let finished = FinishedFlag()
        Task {
            await operation()
            await finished.markFinished()
        }
        let deadline = clock.now().addingTimeInterval(limit)
        while clock.now() < deadline {
            // キャンセルされると Task.sleep がすぐ throw し、sleep なしで空回りするので抜ける（画面を離れたとき）
            if Task.isCancelled {
                return
            }
            if await finished.isFinished {
                return
            }
            await clock.sleep(50_000_000)
        }
    }

    /// 今より早く次の問題へ進まないための、最低の待ち時間の残り
    static func remainingWait(elapsed: TimeInterval, minimum: TimeInterval) -> TimeInterval {
        max(0, minimum - elapsed)
    }
}

/// 待つ処理が使う時計（今の時刻と、ナノ秒の sleep）。
/// テストでは偽の時計を渡し、本物の時間の長さで判定しない（#124）
struct WaitClock {
    let now: () -> Date
    let sleep: (UInt64) async -> Void

    static let system = WaitClock(
        now: { Date() },
        sleep: { try? await Task.sleep(nanoseconds: $0) }
    )
}

private actor FinishedFlag {
    private(set) var isFinished = false

    func markFinished() {
        isFinished = true
    }
}
