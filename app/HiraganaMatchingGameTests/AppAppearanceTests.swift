import Foundation
import Testing

/// アプリはいつも明るい表示にする（#74）。OS が出す起動画面やアラートも明るくするため、Info.plist でも固定する
struct AppAppearanceTests {
    @Test("Info.plist の UIUserInterfaceStyle が Light（ダークモードの端末でも起動画面から明るい）")
    func infoPlistForcesLightStyle() {
        let style = Bundle.main.object(forInfoDictionaryKey: "UIUserInterfaceStyle") as? String
        #expect(style == "Light")
    }
}
