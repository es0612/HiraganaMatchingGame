import SwiftUI

struct GameView: View {
    let selectedLevel: Int
    let levelProgressionService: LevelProgressionService
    let onGameComplete: (Int, Int) -> Void
    let onBackToLevelSelection: () -> Void
    let onRestart: () -> Void
    let onNextLevel: () -> Void
    @State var userSettings: UserSettings?
    
    @State private var gameViewModel: GameViewModel
    @State private var showHint = false
    @State private var hintText = ""
    @State private var showLevelUnlockNotification = false
    @State private var unlockedLevel = 0
    @State private var nextLevelWasUnlockedBeforeGame = false
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    init(selectedLevel: Int = 1,
         levelProgressionService: LevelProgressionService = LevelProgressionService(),
         userSettings: UserSettings? = nil,
         onGameComplete: @escaping (Int, Int) -> Void = { _, _ in },
         onBackToLevelSelection: @escaping () -> Void = {},
         onRestart: @escaping () -> Void = {},
         onNextLevel: @escaping () -> Void = {}) {
        self.selectedLevel = selectedLevel
        self.levelProgressionService = levelProgressionService
        self.userSettings = userSettings
        self.onGameComplete = onGameComplete
        self.onBackToLevelSelection = onBackToLevelSelection
        self.onRestart = onRestart
        self.onNextLevel = onNextLevel
        
        if let settings = userSettings {
            let audioService = AudioService.createWithSettings(settings, startBGM: false)
            let gameLogicService = GameLogicService(userSettings: settings)
            let viewModel = GameViewModel(
                gameLogicService: gameLogicService,
                audioService: audioService,
                levelProgressionService: levelProgressionService
            )
            viewModel.updateUserSettings(settings)
            _gameViewModel = State(initialValue: viewModel)
        } else {
            _gameViewModel = State(initialValue: GameViewModel(
                levelProgressionService: levelProgressionService
            ))
        }
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                LinearGradient(
                    colors: colorScheme == .dark ? [
                        Color.pink.opacity(0.03),
                        Color.orange.opacity(0.02),
                        Color.blue.opacity(0.02)
                    ] : [
                        Color.pink.opacity(0.08),
                        Color.orange.opacity(0.06),
                        Color.blue.opacity(0.04)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if phase == .finished {
                        // 時間切れで終わったときも、答えの表示に関係なく終了画面を出す（#141）
                        GameEndView(
                            model: GameEndModel.make(
                                level: selectedLevel,
                                score: gameViewModel.score,
                                totalQuestions: gameViewModel.totalQuestions,
                                earnedStars: gameViewModel.earnedStars,
                                service: levelProgressionService
                            ),
                            isCompact: geometry.size.width > geometry.size.height,
                            onNextLevel: onNextLevel,
                            onRestart: onRestart,
                            onBack: onBackToLevelSelection
                        )
                        .frame(maxHeight: .infinity)
                    } else {
                        // 選択肢がスクロールせずに全部見える、いちばん大きい段階を使う（#80）。
                        // どの段階にも収まらないときだけ、今までどおりスクロールで見せる
                        ViewThatFits(in: .vertical) {
                            gameContent(scale: .regular)
                            gameContent(scale: .compact)
                            gameContent(scale: .minimum)
                            ScrollView {
                                gameContent(scale: .minimum)
                            }
                        }
                        .frame(maxHeight: .infinity, alignment: .top)
                        
                        BottomControlsView(
                            currentQuestion: gameViewModel.currentQuestion,
                            totalQuestions: gameViewModel.totalQuestions,
                            score: gameViewModel.score,
                            showHints: userSettings?.showHints == true,
                            onBackToLevelSelection: onBackToLevelSelection,
                            onRestart: onRestart,
                            onShowHint: showHintAlert
                        )
                        .padding()
                        .padding(.bottom, max(geometry.safeAreaInsets.bottom, 10))
                        .background(
                            colorScheme == .dark ?
                                Color(.systemBackground).opacity(0.9) :
                                Color.white.opacity(0.9)
                        )
                    }
                }
                .accessibilityIdentifier("ゲーム画面")
            }
            
            // パーティクルエフェクト（「視差効果を減らす」が ON なら出さない #34）
            // その回の正誤で決める（合計点で決めると、2 問目以降に間違えても正解の粒が出ていた。#90）。
            // 出すのは途中で正解したときだけで、まちがえたときと、ゲームが終わったあとは出さない（#129）
            if ParticleEffectView.shouldShow(
                showFeedback: gameViewModel.showFeedback,
                lastAnswerCorrect: gameViewModel.lastAnswerCorrect,
                isGameCompleted: gameViewModel.isGameCompleted,
                reduceMotion: reduceMotion
            ) {
                ParticleEffectView(isCorrect: gameViewModel.lastAnswerCorrect)
                    .allowsHitTesting(false)
                    .zIndex(50)
            }
            
            // ゲーム完了時の紙吹雪
            if gameViewModel.isGameCompleted && gameViewModel.earnedStars > 0 && !reduceMotion {
                ConfettiView()
                    .allowsHitTesting(false)
                    .zIndex(60)
            }
            
            // レベル解放通知オーバーレイ
            if showLevelUnlockNotification {
                LevelUnlockNotificationView(
                    unlockedLevel: unlockedLevel,
                    showNotification: showLevelUnlockNotification
                ) {
                    withAnimation(.easeOut(duration: 0.5)) {
                        showLevelUnlockNotification = false
                    }
                }
                .zIndex(100)
            }
        }
        .onAppear {
            // ゲーム開始前の次レベル解放状態を記録
            let nextLevel = selectedLevel + 1
            nextLevelWasUnlockedBeforeGame = levelProgressionService.isLevelUnlocked(nextLevel)
            
            gameViewModel.startNewGame(level: selectedLevel)
        }
        .onChange(of: gameViewModel.isGameCompleted) {
            if gameViewModel.isGameCompleted {
                // ゲーム完了をContentViewに通知
                onGameComplete(selectedLevel, gameViewModel.earnedStars)
                
                // ゲーム終了後に新しいレベルが解放されたかチェック
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    checkForLevelUnlock()
                }
            }
        }
        .onDisappear {
            // 「戻る」等で画面を離れたら時間制限タイマーを止める。
            // 止めないと画面がない状態で completeGame() が走り、途中結果が統計に書き込まれる (#31)
            gameViewModel.cleanup()
            // ゲーム画面を離れる時にメニューBGMに切り替え
            gameViewModel.audioService.switchToMenuBGM()
        }
        .onChange(of: userSettings) {
            if let settings = userSettings {
                gameViewModel.updateUserSettings(settings)
            }
        }
    }
    
    func updateUserSettings(_ newSettings: UserSettings) {
        userSettings = newSettings
        gameViewModel.updateUserSettings(newSettings)
    }
    
    // MARK: - Private Views
    
    private func gameContent(scale: GameLayoutScale) -> some View {
        VStack(spacing: scale.spacing) {
            headerView
                .accessibilityIdentifier("ゲームヘッダー")
            
            if gameViewModel.showFeedback && !isRevealingAnswer {
                FeedbackView(
                    lastAnswerCorrect: gameViewModel.lastAnswerCorrect,
                    isGameCompleted: gameViewModel.isGameCompleted,
                    earnedStars: gameViewModel.earnedStars
                )
            } else {
                questionArea(scale: scale)
            }
        }
        .padding()
    }
    
    private func questionArea(scale: GameLayoutScale) -> some View {
        VStack(spacing: scale.spacing) {
            InstructionTextView(isRevealingAnswer: isRevealingAnswer)
            
            HiraganaCardView(
                currentHiragana: gameViewModel.currentHiragana,
                showFeedback: gameViewModel.showFeedback && !isRevealingAnswer,
                score: gameViewModel.score,
                scale: scale
            ) { gameViewModel.playHiraganaSound() }
            
            // ヒント表示
            if showHint {
                HintView(
                    hintText: hintText
                ) {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showHint = false
                    }
                }
            }
            
            AnswerChoicesView(
                answerChoices: gameViewModel.answerChoices,
                showFeedback: gameViewModel.showFeedback,
                isProcessingAnswer: gameViewModel.isProcessingAnswer,
                currentHiragana: gameViewModel.currentHiragana,
                isLandscape: isLandscape,
                scale: scale,
                isRevealingAnswer: isRevealingAnswer,
                revealedAnswer: gameViewModel.revealedAnswer,
                selectedAnswer: gameViewModel.selectedAnswer
            ) { selectedAnswer in
                gameViewModel.selectAnswer(selectedAnswer)
            }
        }
        .accessibilityIdentifier("ゲームエリア")
    }
    
    private var headerView: some View {
        HStack {
            LevelBadgeView(level: gameViewModel.currentLevel)
            
            Spacer()
            
            VStack(spacing: 4) {
                ProgressBarView(progress: gameViewModel.getCurrentProgress())
                
                // 時間制限表示
                if gameViewModel.isTimeLimitEnabled() {
                    TimeDisplayView(timeRemaining: gameViewModel.getTimeRemaining())
                }
            }
            
            Spacer()
            
            StarsView(earnedStars: gameViewModel.currentPotentialStars)
        }
    }
    
    // MARK: - Helper Functions
    
    private func showHintAlert() {
        // ヒント設定が無効な場合は表示しない
        guard userSettings?.showHints == true else {
            print("💡 Hint disabled in settings")
            return
        }
        
        hintText = gameViewModel.getHint()
        withAnimation(.easeInOut(duration: 0.3)) {
            showHint = true
        }
        
        // 一定時間後に自動的にヒントを非表示にする
        DispatchQueue.main.asyncAfter(deadline: .now() + AppConstants.Timing.hintAutoHide) {
            withAnimation(.easeInOut(duration: 0.3)) {
                showHint = false
            }
        }
    }
    
    // MARK: - Computed Properties
    
    /// 今の場面（#74 PR5）
    private var phase: GamePhase {
        GamePhase.make(
            showFeedback: gameViewModel.showFeedback,
            lastAnswerCorrect: gameViewModel.lastAnswerCorrect,
            isGameCompleted: gameViewModel.isGameCompleted
        )
    }
    
    /// 間違えたあと、問題と選択肢を残して正解を見せている間（#82）
    private var isRevealingAnswer: Bool {
        gameViewModel.showFeedback && !gameViewModel.lastAnswerCorrect && !gameViewModel.isGameCompleted
    }
    
    private var isLandscape: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .compact
    }
    
    // MARK: - レベル解放通知
    
    private func checkForLevelUnlock() {
        let nextLevel = selectedLevel + 1
        guard nextLevel <= levelProgressionService.getTotalLevels() else { return }
        
        // ゲーム完了後にチェック
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let isNowUnlocked = levelProgressionService.isLevelUnlocked(nextLevel)
            
            // 新規解放の場合のみ通知を表示
            if !nextLevelWasUnlockedBeforeGame && isNowUnlocked {
                unlockedLevel = nextLevel
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                    showLevelUnlockNotification = true
                }
                
                // 一定時間後に自動で閉じる
                DispatchQueue.main.asyncAfter(deadline: .now() + AppConstants.Timing.levelUnlockAutoHide) {
                    withAnimation(.easeOut(duration: 0.5)) {
                        showLevelUnlockNotification = false
                    }
                }
            }
        }
    }
}

#Preview {
    GameView()
}
