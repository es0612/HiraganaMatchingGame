import SwiftUI

struct AchievementsView: View {
    @State private var starUnlockService: StarUnlockService
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass
    
    let onBackPressed: () -> Void
    
    /// ゲーム画面を経由せず開いても合計スターが正しく出るよう、LevelProgressionService を必ず受け取る (#19)
    init(levelProgressionService: LevelProgressionService, onBackPressed: @escaping () -> Void) {
        _starUnlockService = State(initialValue: StarUnlockService(levelProgressionService: levelProgressionService))
        self.onBackPressed = onBackPressed
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景は平らな skyLight（グラデーションと colorScheme の分岐はやめた。#74 PR6）
                AppPalette.skyLight.color
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        headerView
                        
                        statisticsView
                        
                        achievementsGridView
                    }
                    .padding()
                    .padding(.bottom, max(geometry.safeAreaInsets.bottom, 20))
                }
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
                Text("実績・統計")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(AppPalette.ink.color)
                
                Text("あなたの成長記録")
                    .font(.caption)
                    .foregroundStyle(AppPalette.inkSoft.color)
            }
            
            Spacer()
            
            // プレースホルダー
            Color.clear
                .frame(width: 44, height: 44)
        }
    }
    
    private var statisticsView: some View {
        let stats = starUnlockService.getStarStatistics()
        
        return VStack(spacing: 15) {
            Text("統計情報")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundStyle(AppPalette.ink.color)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 15) {
                statisticCard(
                    title: "総スター数",
                    value: "\(stats.totalStars)",
                    icon: "star.fill"
                )
                
                statisticCard(
                    title: "クリア済み",
                    value: "\(stats.totalLevelsCompleted)",
                    icon: "checkmark.circle.fill"
                )
                
                statisticCard(
                    title: "平均スター",
                    value: String(format: "%.1f", stats.averageStarsPerLevel),
                    icon: "chart.line.uptrend.xyaxis"
                )
                
                statisticCard(
                    title: "最高連続",
                    value: "\(stats.highestStreak)",
                    icon: "flame.fill"
                )
                
                statisticCard(
                    title: "プレイ時間",
                    value: formatTime(stats.totalTimePlayed),
                    icon: "clock.fill"
                )
                
                statisticCard(
                    title: "平均正解率",
                    value: "\(Int(stats.averageAccuracy * 100))%",
                    icon: "target"
                )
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
    
    /// 統計のタイル。白いカードの中なので skyLight で塗り、アイコンは skyDeep（項目ごとの色はやめた。#74 PR6）
    private func statisticCard(title: String, value: String, icon: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(AppPalette.skyDeep.color)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(AppPalette.ink.color)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(AppPalette.inkSoft.color)
                .multilineTextAlignment(.center)
        }
        .frame(minHeight: 80)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.medium)
                .fill(AppPalette.skyLight.color)
        )
    }
    
    private var achievementsGridView: some View {
        let unlockedAchievements = starUnlockService.getUnlockedAchievements()
        let allAchievements = Achievement.allCases
        
        return VStack(spacing: 15) {
            Text("実績")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundStyle(AppPalette.ink.color)
            
            Text("獲得した実績: \(unlockedAchievements.count)/\(allAchievements.count)")
                .font(.subheadline)
                .foregroundStyle(AppPalette.inkSoft.color)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: isLandscape ? 3 : 2), spacing: 20) {
                ForEach(allAchievements, id: \.self) { achievement in
                    achievementCard(achievement, isUnlocked: unlockedAchievements.contains(achievement))
                }
            }
        }
    }
    
    /// 達成した実績は sunny の円に ink のアイコン、まだのものは薄い円に inkSoft のアイコン
    /// （実績ごとの 6 色はやめて 1 色にした。PO 判断 2026-12-06、#74 PR6）。説明文は薄くしない
    private func achievementCard(_ achievement: Achievement, isUnlocked: Bool) -> some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(isUnlocked ? AppPalette.sunny.color : AppPalette.ink.color.opacity(0.08))
                    .frame(width: 60, height: 60)
                
                Image(systemName: achievement.iconName)
                    .font(.title2)
                    .foregroundStyle(isUnlocked ? AppPalette.ink.color : AppPalette.inkSoft.color)
            }
            
            VStack(spacing: 4) {
                Text(achievement.rawValue)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(isUnlocked ? AppPalette.ink.color : AppPalette.inkSoft.color)
                    .multilineTextAlignment(.center)
                
                Text(achievement.description)
                    .font(.caption)
                    .foregroundStyle(AppPalette.inkSoft.color)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            
            achievementStatus(isUnlocked: isUnlocked)
        }
        .frame(height: 160)
        .frame(maxWidth: .infinity)
        .padding()
        .background(achievementCardBackground(isUnlocked: isUnlocked))
        .scaleEffect(isUnlocked ? 1.0 : 0.95)
        .animation(.easeInOut(duration: 0.2), value: isUnlocked)
    }
    
    @ViewBuilder
    private func achievementStatus(isUnlocked: Bool) -> some View {
        if isUnlocked {
            HStack(spacing: 4) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                Text("達成済み")
                    .font(.caption2)
                    .fontWeight(.bold)
            }
            .foregroundStyle(AppPalette.success.color)
        } else {
            Text("未達成")
                .font(.caption2)
                .foregroundStyle(AppPalette.inkSoft.color)
        }
    }
    
    /// 達成したカードは白に sunny のふちと影。まだのカードは薄い白で影なし
    private func achievementCardBackground(isUnlocked: Bool) -> some View {
        RoundedRectangle(cornerRadius: AppRadius.medium)
            .fill(isUnlocked ? AppPalette.white.color : AppPalette.white.color.opacity(0.6))
            .stroke(
                isUnlocked ? AppPalette.sunny.color : AppPalette.ink.color.opacity(0.1),
                lineWidth: 2
            )
            .appCardShadow(isVisible: isUnlocked)
    }
    
    // MARK: - Helper Functions
    
    private func formatTime(_ seconds: Double) -> String {
        let minutes = Int(seconds) / 60
        let remainingSeconds = Int(seconds) % 60
        
        if minutes > 0 {
            return "\(minutes)分\(remainingSeconds)秒"
        } else {
            return "\(remainingSeconds)秒"
        }
    }
    
    // MARK: - Computed Properties
    
    private var isLandscape: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .compact
    }
}

#Preview {
    AchievementsView(levelProgressionService: LevelProgressionService()) {
        print("Back pressed")
    }
}
