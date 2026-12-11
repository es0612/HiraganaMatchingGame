import SwiftUI

struct GameView: View {
    let selectedLevel: Int
    let levelProgressionService: LevelProgressionService
    let onGameComplete: (Int, Int) -> Void
    let onBackToLevelSelection: () -> Void
    let onRestart: () -> Void
    /// 引数は「つぎの レベル」で進む先のレベル（#164）
    let onNextLevel: (Int) -> Void
    @State var userSettings: UserSettings?
    
    @State private var gameViewModel: GameViewModel
    @State private var showLevelUnlockNotification = false
    @State private var unlockedLevel = 0
    /// ゲームを始める前に開いていたレベル。nil は、まだ記録していない（#164）
    @State private var unlockedLevelsBeforeGame: Set<Int>?
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    init(selectedLevel: Int = 1,
         levelProgressionService: LevelProgressionService = LevelProgressionService(),
         userSettings: UserSettings? = nil,
         onGameComplete: @escaping (Int, Int) -> Void = { _, _ in },
         onBackToLevelSelection: @escaping () -> Void = {},
         onRestart: @escaping () -> Void = {},
         onNextLevel: @escaping (Int) -> Void = { _ in }) {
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
                AppPalette.skyLight.color
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if phase == .finished {
                        // 時間切れで終わったときも、答えの表示に関係なく終了画面を出す（#141）
                        let model = endModel
                        GameEndView(
                            model: model,
                            isCompact: isWide(geometry.size),
                            onNextLevel: {
                                if let nextLevel = model.nextLevel {
                                    onNextLevel(nextLevel)
                                }
                            },
                            onRestart: onRestart,
                            onBack: onBackToLevelSelection
                        )
                        .frame(maxHeight: .infinity)
                    } else {
                        // 選択肢がスクロールせずに全部見える、いちばん大きい段階を使う（#80）。
                        // どの段階にも収まらないときだけ、今までどおりスクロールで見せる
                        let isWide = isWide(geometry.size)
                        ViewThatFits(in: .vertical) {
                            gameContent(scale: .regular, isWide: isWide)
                            gameContent(scale: .compact, isWide: isWide)
                            gameContent(scale: .minimum, isWide: isWide)
                            ScrollView {
                                gameContent(scale: .minimum, isWide: isWide)
                            }
                        }
                        .frame(maxHeight: .infinity, alignment: .top)
                        
                        BottomControlsView(
                            showHints: userSettings?.showHints == true,
                            onBackToLevelSelection: onBackToLevelSelection,
                            onShowHint: showHintAlert
                        )
                        .padding()
                        .padding(.bottom, max(geometry.safeAreaInsets.bottom, 10))
                        .background(AppPalette.white.color)
                    }
                }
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
                // GeometryReader は中身を左上に置くので、画面いっぱいの枠で真ん中に置く（#74 PR5 最終レビュー M3）
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .zIndex(100)
            }
        }
        .onAppear {
            // ゲームを始める前に開いていたレベルを記録する。終わった後と比べて、新しく開いたレベルを知らせる（#164）。
            // 下の startNewGame と同じ場所で取る（画面が出直したときはゲームも始め直すので、記録もそのときのものにする）
            unlockedLevelsBeforeGame = LevelUnlockNotice.unlockedLevels(in: levelProgressionService)
            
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
    
    /// `isWide` は iPhone の横向き（`GameLayout.isWide`。#74 PR5）
    private func gameContent(scale: GameLayoutScale, isWide: Bool) -> some View {
        VStack(spacing: scale.spacing) {
            headerView
                .accessibilityIdentifier("ゲームヘッダー")
            
            if phase == .praising {
                // 正解したら、問題の代わりにもっちーがにっこりしてほめる（#74 PR5）
                GamePraiseView(isCompact: scale != .regular || isWide)
            } else if isWide {
                // 横向きは、左に問題のカード、右に吹き出しと選択肢を置く（縦に積むと選択肢が下の帯の裏に隠れた）
                HStack(alignment: .center, spacing: scale.spacing) {
                    hiraganaCard(scale: scale)
                    VStack(spacing: scale.spacing) {
                        mocchiBubble(isCompact: true)
                        hint
                        answerChoices(scale: scale, isWide: true)
                    }
                }
            } else {
                VStack(spacing: scale.spacing) {
                    mocchiBubble(isCompact: scale != .regular)
                    hiraganaCard(scale: scale)
                    hint
                    answerChoices(scale: scale, isWide: false)
                }
            }
        }
        .padding()
    }
    
    /// 出題の文とまちがいのはげましは、もっちーの吹き出しで出す（#74 PR5）
    @ViewBuilder
    private func mocchiBubble(isCompact: Bool) -> some View {
        if let line = GameMocchiLine.make(
            phase: phase,
            currentHiragana: gameViewModel.currentHiragana,
            isHintShown: gameViewModel.hintText != nil
        ) {
            MocchiBubbleRow(line: line, isCompact: isCompact)
        }
    }
    
    private func hiraganaCard(scale: GameLayoutScale) -> some View {
        HiraganaCardView(
            currentHiragana: gameViewModel.currentHiragana,
            showFeedback: gameViewModel.showFeedback && !isRevealingAnswer,
            score: gameViewModel.score,
            scale: scale
        ) { gameViewModel.playHiraganaSound() }
    }
    
    @ViewBuilder
    private var hint: some View {
        // ヒントの状態は GameViewModel が持ち、問題が変わったら消す（#159）
        if let hintText = gameViewModel.hintText {
            HintView(
                hintText: hintText
            ) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    gameViewModel.hideHint()
                }
            }
        }
    }
    
    private func answerChoices(scale: GameLayoutScale, isWide: Bool) -> some View {
        AnswerChoicesView(
            answerChoices: gameViewModel.answerChoices,
            showFeedback: gameViewModel.showFeedback,
            isProcessingAnswer: gameViewModel.isProcessingAnswer,
            currentHiragana: gameViewModel.currentHiragana,
            isLandscape: isWide || isLandscape,
            scale: scale,
            isRevealingAnswer: isRevealingAnswer,
            revealedAnswer: gameViewModel.revealedAnswer,
            selectedAnswer: gameViewModel.selectedAnswer
        ) { selectedAnswer in
            gameViewModel.selectAnswer(selectedAnswer)
        }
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
        
        // 出題中でなければ（ほめている・正解を見せている・終わった）受け付けない（#159）
        var generation: Int?
        withAnimation(.easeInOut(duration: 0.3)) {
            generation = gameViewModel.requestHint()
        }
        guard let generation else { return }
        
        // 一定時間後に自動的にヒントを非表示にする。そのあとに出し直したヒントは閉じない（#159）
        DispatchQueue.main.asyncAfter(deadline: .now() + AppConstants.Timing.hintAutoHide) {
            withAnimation(.easeInOut(duration: 0.3)) {
                gameViewModel.hideHint(generation: generation)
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
    
    /// iPhone の横向きか（`GameLayout.isWide`。#74 PR5 最終レビュー I3）
    private func isWide(_ size: CGSize) -> Bool {
        GameLayout.isWide(width: size.width, height: size.height, verticalSizeClass: verticalSizeClass)
    }
    
    private var isLandscape: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .compact
    }
    
    // MARK: - レベル解放通知
    
    /// この回で新しく開いて知らせるレベル。遊んだレベルの次とは限らない（#164）
    private var newlyUnlockedLevel: Int? {
        LevelUnlockNotice.level(
            before: unlockedLevelsBeforeGame,
            after: LevelUnlockNotice.unlockedLevels(in: levelProgressionService)
        )
    }
    
    /// 終了画面の中身。新しく開いたレベルがあれば、「つぎの レベル」をそこへ向ける（#164）。
    /// `GameViewModel` はゲームを終えるのと同じ処理の中で星を記録するので、終了画面を描く時点で記録は出そろっている
    /// （`LevelUnlockNoticeTests` の「ゲームが終わったと分かる時点で…」が確かめる）
    private var endModel: GameEndModel {
        GameEndModel.make(
            level: selectedLevel,
            score: gameViewModel.score,
            totalQuestions: gameViewModel.totalQuestions,
            earnedStars: gameViewModel.earnedStars,
            service: levelProgressionService,
            newlyUnlockedLevel: gameViewModel.isGameCompleted ? newlyUnlockedLevel : nil
        )
    }
    
    private func checkForLevelUnlock() {
        // ゲーム完了後にチェック
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            // 新しく開いたレベルがあるときだけ通知を表示
            if let newLevel = newlyUnlockedLevel {
                unlockedLevel = newLevel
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
