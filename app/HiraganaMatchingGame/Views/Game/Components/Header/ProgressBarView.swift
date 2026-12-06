import SwiftUI

struct ProgressBarView: View {
    let progress: Double
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AppPalette.ink.color.opacity(0.1))
                    .frame(height: 10)
                
                Capsule()
                    .fill(AppPalette.sky.color)
                    .frame(width: geometry.size.width * progress, height: 10)
                    .animation(.easeInOut(duration: 0.3), value: progress)
            }
        }
        .frame(height: 10)
        .frame(maxWidth: 200)
    }
}

#Preview {
    VStack(spacing: 20) {
        ProgressBarView(progress: 0.3)
        ProgressBarView(progress: 0.7)
        ProgressBarView(progress: 1.0)
    }
    .padding()
}
