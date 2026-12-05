import SwiftUI

extension View {
    /// アプリはいつも明るい表示にする（ダークモードに追従しない。PO 判断 2026-12-05、#74）。
    /// シートは環境を引き継がないことがあるので、シートの中身にも付ける（#74）
    func appLightAppearance() -> some View {
        preferredColorScheme(.light)
    }
}
