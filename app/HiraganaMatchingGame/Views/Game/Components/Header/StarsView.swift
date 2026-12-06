import SwiftUI

struct StarsView: View {
    let earnedStars: Int
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0 ..< 3, id: \.self) { index in
                Image(systemName: index < earnedStars ? "star.fill" : "star")
                    .foregroundStyle(index < earnedStars ? AppPalette.sunny.color : AppPalette.ink.color.opacity(0.25))
                    .font(AppFont.rounded(.title2))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AccessibilityText.stars(earnedStars))
    }
}

#Preview {
    VStack(spacing: 20) {
        StarsView(earnedStars: 0)
        StarsView(earnedStars: 1)
        StarsView(earnedStars: 2)
        StarsView(earnedStars: 3)
    }
    .padding()
}
