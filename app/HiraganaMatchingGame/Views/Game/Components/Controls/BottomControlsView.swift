import SwiftUI

struct BottomControlsView: View {
    let currentQuestion: Int
    let totalQuestions: Int
    let score: Int
    let showHints: Bool
    let onBackToLevelSelection: () -> Void
    let onRestart: () -> Void
    let onShowHint: () -> Void
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        HStack {
            // 1 行に収まらないときは「正解」の途中で折り返さず 2 行に分ける (#34)
            ViewThatFits(in: .horizontal) {
                Text("問題: \(currentQuestion)/\(totalQuestions)　正解: \(score)")
                    .lineLimit(1)
                VStack(alignment: .leading, spacing: 2) {
                    Text("問題: \(currentQuestion)/\(totalQuestions)")
                    Text("正解: \(score)")
                }
            }
            .font(.caption)
            .foregroundColor(colorScheme == .dark ? Color.gray.opacity(0.8) : Color.gray)
            
            Spacer()
            
            // 終わったあとのボタンは終了画面（GameEndView）が出す（#74 PR5）
            HStack(spacing: 15) {
                SettingsButtonView(onBackToLevelSelection: onBackToLevelSelection)
                
                NextButtonView(
                    isGameCompleted: false,
                    showHints: showHints,
                    onRestart: onRestart,
                    onShowHint: onShowHint
                )
            }
            // ボタンの幅を削らず、左の進み具合の文字を折り返させる (#34)
            .fixedSize(horizontal: true, vertical: false)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        // During gameplay
        BottomControlsView(
            currentQuestion: 5,
            totalQuestions: 10,
            score: 3,
            showHints: true,
            onBackToLevelSelection: { print("Back") },
            onRestart: { print("Restart") },
            onShowHint: { print("Hint") }
        )
    }
    .padding()
}
