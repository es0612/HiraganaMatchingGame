import SwiftUI

struct HintView: View {
    let hintText: String
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(AppPalette.skyDeep.color)
                    .font(.title2)
                Text("ヒント")
                    .font(AppFont.rounded(.headline))
                    .foregroundStyle(AppPalette.ink.color)
                Spacer()
                Button("×") {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        onClose()
                    }
                }
                .foregroundStyle(AppPalette.ink.color)
                .font(.title2)
                .accessibilityLabel(AccessibilityText.closeHint)
            }
            
            Text(hintText)
                .font(AppFont.rounded(.body))
                .foregroundStyle(AppPalette.ink.color)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
        // 影は形だけに付ける（中の文字に影を乗せない）
        .background {
            RoundedRectangle(cornerRadius: AppRadius.medium)
                .fill(AppPalette.white.color)
                .appCardShadow()
        }
        .padding(.horizontal)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

#Preview {
    VStack(spacing: 20) {
        HintView(hintText: "「あ」の音を聞いて、同じ音で始まる絵を探してみましょう！") {
            print("Close hint")
        }
        
        HintView(hintText: "これは短いヒントです。") {
            print("Close hint")
        }
    }
    .padding()
}
