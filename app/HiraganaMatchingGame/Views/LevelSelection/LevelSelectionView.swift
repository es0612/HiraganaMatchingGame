import SwiftUI

/// ホーム（レベル選択）。上の帯にもっちーとあいさつ、真ん中にレベルのカード、下に固定したメニューの帯（#74 PR4）
struct LevelSelectionView: View {
    @State var levelSelectionViewModel: LevelSelectionViewModel
    
    let onLevelSelected: (Int) -> Void
    let onCharacterCollectionPressed: () -> Void
    let onAchievementsPressed: () -> Void
    let onSettingsPressed: () -> Void
    
    private var levelProgressionService: LevelProgressionService {
        levelSelectionViewModel.levelProgressionService
    }
    
    var body: some View {
        GeometryReader { geometry in
            // SE の横向きは size class が縦と同じになるので、実際の幅と高さで決める
            let isLandscape = geometry.size.width > geometry.size.height
            ScrollView {
                VStack(spacing: 0) {
                    header(isLandscape: isLandscape)
                    levelGrid(isLandscape: isLandscape)
                        .accessibilityIdentifier("レベル選択グリッド")
                }
            }
            // 帯を足す前に付ける（後ろに付けると、帯のボタンの識別子まで上書きされる）
            .accessibilityIdentifier("レベル選択画面")
            .background(AppPalette.skyLight.color.ignoresSafeArea())
            // ステータスバーの裏に帯を敷き、スクロールしたカードが時刻などと重ならないようにする（#81）。
            // 高さ 0 の部品の背景は上の safe area まで広がる
            .safeAreaInset(edge: .top, spacing: 0) {
                Color.clear
                    .frame(height: 0)
                    .background(AppPalette.sky.color)
            }
            // メニューの帯は下に固定する。スクロールの中身は帯の上で終わる
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HomeMenuBar(onSelect: select)
            }
        }
        .onAppear {
            // ゲームから戻ったとき、取ったスターと開いたレベルをすぐ出す
            levelSelectionViewModel.refreshProgress()
        }
    }
    
    private func header(isLandscape: Bool) -> some View {
        HStack(spacing: 12) {
            MocchiView(expression: .normal, size: isLandscape ? 64 : 96)
            Text(AccessibilityText.homeGreeting)
                .font(AppFont.rounded(.title2))
                .foregroundStyle(AppPalette.ink.color)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(AppPalette.white.color, in: RoundedRectangle(cornerRadius: AppRadius.large))
            Spacer(minLength: 0)
            totalStars
        }
        .padding(.horizontal, 16)
        .padding(.vertical, isLandscape ? 8 : 16)
        .frame(maxWidth: .infinity)
        .background(AppPalette.sky.color)
    }
    
    private var totalStars: some View {
        let total = levelProgressionService.getTotalStars()
        return HStack(spacing: 4) {
            Image(systemName: "star.fill")
            Text("\(total)")
        }
        .font(AppFont.rounded(.headline))
        .foregroundStyle(AppPalette.ink.color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(AppPalette.sunny.color, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AccessibilityText.homeTotalStars(total))
    }
    
    private func levelGrid(isLandscape: Bool) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: isLandscape ? 5 : 3)
        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(LevelCardModel.all(service: levelProgressionService)) { card in
                LevelCardView(card: card, isCompact: isLandscape) {
                    onLevelSelected(card.level)
                }
            }
        }
        .padding(16)
    }
    
    private func select(_ item: HomeMenuItem) {
        switch item {
        case .collection: onCharacterCollectionPressed()
        case .achievements: onAchievementsPressed()
        case .settings: onSettingsPressed()
        }
    }
}

#Preview {
    LevelSelectionView(
        levelSelectionViewModel: LevelSelectionViewModel(),
        onLevelSelected: { level in
            print("Selected level: \(level)")
        },
        onCharacterCollectionPressed: {
            print("Character collection pressed")
        },
        onAchievementsPressed: {
            print("Achievements pressed")
        },
        onSettingsPressed: {
            print("Settings pressed")
        }
    )
}
