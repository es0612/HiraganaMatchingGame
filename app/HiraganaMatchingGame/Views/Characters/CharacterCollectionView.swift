import SwiftUI

struct CharacterCollectionView: View {
    @State private var starUnlockService: StarUnlockService
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    let onBackPressed: () -> Void
    
    /// ゲーム画面を経由せず開いても合計スターが正しく出るよう、LevelProgressionService を必ず受け取る (#19)
    init(levelProgressionService: LevelProgressionService, onBackPressed: @escaping () -> Void) {
        _starUnlockService = State(initialValue: StarUnlockService(levelProgressionService: levelProgressionService))
        self.onBackPressed = onBackPressed
    }
    
    var body: some View {
        GeometryReader { _ in
            ZStack {
                // 背景は平らな skyLight（グラデーションと colorScheme の分岐はやめた。#74 PR6）
                AppPalette.skyLight.color
                    .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    headerView
                    
                    progressSummaryView
                    
                    characterGridView
                    
                    Spacer()
                    
                    footerView
                }
                .padding()
            }
        }
    }
    
    private var headerView: some View {
        HStack {
            Button(action: onBackPressed) {
                Image(systemName: "arrow.left.circle.fill")
                    .font(.title2)
                    .foregroundStyle(AppPalette.ink.color)
            }
            .accessibilityLabel(AccessibilityText.back)
            
            Spacer()
            
            VStack {
                Text("ひらがなコレクション")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(AppPalette.ink.color)
                
                Text("集めた文字たち")
                    .font(.caption)
                    .foregroundStyle(AppPalette.inkSoft.color)
            }
            
            Spacer()
            
            // プレースホルダー（左右対称にするため）
            Color.clear
                .frame(width: 44, height: 44)
        }
    }
    
    private var progressSummaryView: some View {
        let progress = starUnlockService.getUnlockProgress()
        
        return VStack(spacing: 15) {
            HStack {
                VStack(alignment: .leading) {
                    Text("解放済み文字")
                        .font(.caption)
                        .foregroundStyle(AppPalette.inkSoft.color)
                    
                    Text("\(progress.unlockedCount)/\(progress.totalCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(AppPalette.ink.color)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("進捗")
                        .font(.caption)
                        .foregroundStyle(AppPalette.inkSoft.color)
                    
                    Text("\(Int(progress.progressPercentage * 100))%")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(AppPalette.ink.color)
                }
            }
            
            CollectionProgressBar(progress: progress.progressPercentage)
            
            HStack {
                Text("現在: \(progress.currentGroup)")
                    .font(.caption)
                    .foregroundStyle(AppPalette.inkSoft.color)
                
                Spacer()
                
                if let nextGroup = progress.nextGroup,
                   let nextUnlock = starUnlockService.getNextUnlockInfo() {
                    Text("次: \(nextGroup) (\(nextUnlock.requiredStars)スター)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(AppPalette.ink.color)
                }
            }
        }
        .padding()
        // 影は形だけに付ける（中の文字に影を乗せない）
        .background {
            RoundedRectangle(cornerRadius: AppRadius.large)
                .fill(AppPalette.white.color)
                .appCardShadow()
        }
    }
    
    private var characterGridView: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: isLandscape ? 10 : 6)
        let allCharacters = getAllHiraganaCharacters()
        
        return ScrollView {
            LazyVGrid(columns: columns, spacing: 15) {
                ForEach(allCharacters, id: \.self) { character in
                    characterCard(character)
                }
            }
            .padding(.horizontal)
            // カードの影が上下で切れないよう、少しすき間を取る
            .padding(.vertical, 4)
        }
    }
    
    private func characterCard(_ character: String) -> some View {
        let isUnlocked = starUnlockService.isCharacterUnlocked(character)
        
        return VStack(spacing: 8) {
            ZStack {
                characterCardBackground(isUnlocked: isUnlocked)
                
                if isUnlocked {
                    Text(character)
                        .font(.system(size: characterCardSize * 0.5, weight: .bold))
                        .foregroundStyle(AppPalette.ink.color)
                        .scaleEffect(1.0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: isUnlocked)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: characterCardSize * 0.3))
                        .foregroundStyle(AppPalette.inkSoft.color)
                        .rotationEffect(.degrees(-10))
                        .animation(reduceMotion ? nil : .easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: isUnlocked)
                }
                
                if isUnlocked {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption2)
                                .foregroundStyle(AppPalette.success.color)
                                .scaleEffect(1.2)
                                .animation(.spring(response: 0.4, dampingFraction: 0.6).delay(0.1), value: isUnlocked)
                        }
                        Spacer()
                    }
                    .padding(4)
                }
            }
            
            Text(getCharacterReading(character))
                .font(.caption2)
                .foregroundStyle(isUnlocked ? AppPalette.ink.color : AppPalette.inkSoft.color)
                .lineLimit(1)
        }
    }
    
    /// 開いた文字は白いカードに sky のふち（行ごとの色はやめて 1 色にした。PO 判断 2026-12-06、#74 PR6）。
    /// まだの文字は薄い白で影なし。中の文字は薄くせず、鍵の絵と塗りでロックを示す
    private func characterCardBackground(isUnlocked: Bool) -> some View {
        RoundedRectangle(cornerRadius: AppRadius.small)
            .fill(isUnlocked ? AppPalette.white.color : AppPalette.white.color.opacity(0.6))
            .stroke(
                isUnlocked ? AppPalette.sky.color : AppPalette.ink.color.opacity(0.1),
                lineWidth: isUnlocked ? 2 : 1
            )
            .frame(width: characterCardSize, height: characterCardSize)
            .appCardShadow(isVisible: isUnlocked)
    }
    
    private var footerView: some View {
        VStack(spacing: 15) {
            if let nextUnlock = starUnlockService.getNextUnlockInfo() {
                VStack(spacing: 8) {
                    Text("次の解放まで")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(AppPalette.ink.color)
                    
                    Text("\(nextUnlock.requiredStars)スター必要")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundStyle(AppPalette.ink.color)
                    
                    HStack(spacing: 4) {
                        ForEach(nextUnlock.charactersToUnlock.prefix(5), id: \.self) { character in
                            Text(character)
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundStyle(AppPalette.ink.color)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: AppRadius.small)
                                        .fill(AppPalette.sunny.color)
                                )
                        }
                    }
                }
                .padding()
                .background {
                    RoundedRectangle(cornerRadius: AppRadius.large)
                        .fill(AppPalette.white.color)
                        .appCardShadow()
                }
            }
            
            // 実績表示
            achievementsView
        }
    }
    
    private var achievementsView: some View {
        let achievements = starUnlockService.getUnlockedAchievements()
        
        return VStack(spacing: 10) {
            if !achievements.isEmpty {
                Text("獲得した実績")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(AppPalette.ink.color)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(achievements), id: \.self) { achievement in
                            achievementBadge(achievement)
                        }
                    }
                    .padding(.horizontal)
                }
            } else {
                Text("レベルをクリアして実績を獲得しよう！")
                    .font(.caption)
                    .foregroundStyle(AppPalette.inkSoft.color)
                    .multilineTextAlignment(.center)
            }
        }
    }
    
    /// 獲得した実績は sunny の円に ink のアイコン（実績画面と同じ。#74 PR6）
    private func achievementBadge(_ achievement: Achievement) -> some View {
        VStack(spacing: 4) {
            Image(systemName: achievement.iconName)
                .font(.title2)
                .foregroundStyle(AppPalette.ink.color)
                .frame(width: 40, height: 40)
                .background(
                    Circle()
                        .fill(AppPalette.sunny.color)
                )
            
            Text(achievement.rawValue)
                .font(.caption2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .foregroundStyle(AppPalette.ink.color)
                .frame(width: 60)
        }
    }
    
    // MARK: - Helper Functions
    
    private func getAllHiraganaCharacters() -> [String] {
        HiraganaCatalog.allCharacters
    }
    
    private func getCharacterReading(_ character: String) -> String {
        let readings: [String: String] = [
            "あ": "あり", "い": "いぬ", "う": "うさぎ", "え": "えび", "お": "おに",
            "か": "かに", "き": "きりん", "く": "くま", "け": "けーき", "こ": "こおり",
            "さ": "さる", "し": "しか", "す": "すいか", "せ": "せっけん", "そ": "そっくす",
            "た": "たこ", "ち": "ちょう", "つ": "つり", "て": "て", "と": "とけい",
            "な": "なす", "に": "にんじん", "ぬ": "ぬいぐるみ", "ね": "ねこ", "の": "のはら",
            "は": "はな", "ひ": "ひよこ", "ふ": "ふうせん", "へ": "へび", "ほ": "ほし",
            "ま": "まめ", "み": "みかん", "む": "むし", "め": "めがね", "も": "もも",
            "や": "やま", "ゆ": "ゆき", "よ": "よる",
            "ら": "らいおん", "り": "りんご", "る": "るびー", "れ": "れもん", "ろ": "ろうそく",
            "わ": "わに", "を": "ほんを よむ", "ん": "ん"
        ]
        return readings[character] ?? character
    }
    
    // MARK: - Computed Properties
    
    private var isLandscape: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .compact
    }
    
    private var characterCardSize: CGFloat {
        isLandscape ? 50 : 60
    }
}

#Preview {
    CharacterCollectionView(levelProgressionService: LevelProgressionService()) {
        print("Back pressed")
    }
}

/// コレクションの進み具合のバー。下地は ink の 10%、塗りは sky（ゲーム画面の ProgressBarView と同じ色。幅は画面いっぱい）
private struct CollectionProgressBar: View {
    let progress: Double
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AppPalette.ink.color.opacity(0.1))
                Capsule()
                    .fill(AppPalette.sky.color)
                    .frame(width: geometry.size.width * min(max(progress, 0), 1))
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
    }
}
