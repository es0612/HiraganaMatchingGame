import Foundation

/// 保護者ゲートのまちがいの回数と、ロックの終わる時刻（#143）
/// ゲートは開くたびに ViewModel を作り直すので、画面を開き直してもロックが外れないよう UserDefaults に持つ
final class ParentalGateLockStore {
    private enum Key {
        static let consecutiveWrongCount = "ParentalGate.consecutiveWrongCount"
        static let lockedUntil = "ParentalGate.lockedUntil"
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
        get { userDefaults.object(forKey: Key.lockedUntil) as? Date }
        set {
            if let newValue {
                userDefaults.set(newValue, forKey: Key.lockedUntil)
            } else {
                userDefaults.removeObject(forKey: Key.lockedUntil)
            }
        }
    }
}
