import Foundation

/// 保護者ゲートのまちがいの回数と、ロックの終わる時刻（#143）
/// ゲートは開くたびに ViewModel を作り直すので、画面を開き直してもロックが外れないよう UserDefaults に持つ
final class ParentalGateLockStore {
    private enum Key {
        static let consecutiveWrongCount = "ParentalGate.consecutiveWrongCount"
        static let lockedUntil = "ParentalGate.lockedUntil"
        static let lastWrongAt = "ParentalGate.lastWrongAt"
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    var consecutiveWrongCount: Int {
        get { userDefaults.integer(forKey: Key.consecutiveWrongCount) }
        set { userDefaults.set(newValue, forKey: Key.consecutiveWrongCount) }
    }

    var lockedUntil: Date? {
        get { date(forKey: Key.lockedUntil) }
        set { setDate(newValue, forKey: Key.lockedUntil) }
    }

    /// 最後にまちがえた時刻。時間がたったら回数を数え直すのに使う
    var lastWrongAt: Date? {
        get { date(forKey: Key.lastWrongAt) }
        set { setDate(newValue, forKey: Key.lastWrongAt) }
    }

    private func date(forKey key: String) -> Date? {
        userDefaults.object(forKey: key) as? Date
    }

    private func setDate(_ value: Date?, forKey key: String) {
        if let value {
            userDefaults.set(value, forKey: key)
        } else {
            userDefaults.removeObject(forKey: key)
        }
    }
}
