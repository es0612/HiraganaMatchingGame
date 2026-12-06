import SwiftUI

/// ゲーム中の下の帯。「もどる」と「ヒント」だけ（#74 PR5。進み具合は上の帯のバーで見せる）
struct BottomControlsView: View {
    let showHints: Bool
    let onBackToLevelSelection: () -> Void
    let onShowHint: () -> Void
    
    var body: some View {
        HStack {
            SettingsButtonView(onBackToLevelSelection: onBackToLevelSelection)
            
            Spacer()
            
            NextButtonView(showHints: showHints, onShowHint: onShowHint)
        }
    }
}

#Preview {
    BottomControlsView(
        showHints: true,
        onBackToLevelSelection: {},
        onShowHint: {}
    )
    .padding()
}
