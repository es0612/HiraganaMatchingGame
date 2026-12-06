//
//  TutorialView.swift
//  HiraganaMatchingGame
//
//

import SwiftUI

/// チュートリアルをどこから開いたか（#74 PR3）
enum TutorialEntry {
    /// 初めての起動。終わりのボタンでレベル 1 のゲームに入る
    case firstLaunch
    /// 設定の「チュートリアルを見る」。終わりのボタンで閉じるだけ
    case settings
    
    var finishTitle: String {
        switch self {
        case .firstLaunch: AccessibilityText.tutorialPlay
        case .settings: AccessibilityText.tutorialClose
        }
    }
    
    var startsGame: Bool {
        self == .firstLaunch
    }
}

/// チュートリアルの動きの値。「視差効果を減らす」がオンなら動かさない（#74）
enum TutorialAnimation {
    /// 正解したときのもっちーの大きさ（1.0 = 等倍）
    static func bounceScale(reduceMotion: Bool) -> CGFloat {
        reduceMotion ? 1.0 : 1.15
    }
    
    /// まちがえたカードを左右にゆらす幅（pt）
    static func shakeOffset(reduceMotion: Bool) -> CGFloat {
        reduceMotion ? 0 : 8
    }
}

/// もっちーと一緒に練習の 1 問を解くチュートリアル（#74 PR3）。
/// 上は sky の帯（もっちーと吹き出し）、下は skyLight の地（選択肢・終わりのボタン）。
/// もっちーは帯の青の上にだけ置き、白い地に触れさせない（白い体が白に溶けるため）
struct TutorialView: View {
    @Binding var isPresented: Bool
    let entry: TutorialEntry
    let onPlay: () -> Void
    
    /// シートを開くたびに作り直されるので、2 回目に開いても出題から始まる
    @State private var viewModel = TutorialViewModel(audioService: .shared)
    @State private var shakingChoiceID: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    init(isPresented: Binding<Bool>, entry: TutorialEntry = .settings, onPlay: @escaping () -> Void = {}) {
        _isPresented = isPresented
        self.entry = entry
        self.onPlay = onPlay
    }
    
    var body: some View {
        GeometryReader { geometry in
            let mocchiSize = min(min(geometry.size.width, geometry.size.height) * 0.32, 160)
            // 縦に収まらないとき（横向きの SE など）は、帯を左、選択肢を右に並べる
            ViewThatFits(in: .vertical) {
                VStack(spacing: 0) {
                    stage(mocchiSize: mocchiSize)
                    answers
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                HStack(spacing: 0) {
                    stage(mocchiSize: mocchiSize)
                    answers
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .background(AppPalette.skyLight.color.ignoresSafeArea())
        .overlay(alignment: .topTrailing) {
            dismissButton
        }
        .task {
            await viewModel.announce()
        }
        .appTextSizeLimit()
        .appLightAppearance()
    }
    
    // MARK: - 上の帯（もっちーと吹き出し）
    
    private func stage(mocchiSize: CGFloat) -> some View {
        HStack(spacing: 12) {
            MocchiView(expression: viewModel.expression, size: mocchiSize)
                .scaleEffect(
                    viewModel.phase == .praise ? TutorialAnimation.bounceScale(reduceMotion: reduceMotion) : 1.0
                )
                .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.5), value: viewModel.phase)
            bubble
        }
        .padding(.horizontal, 16)
        .padding(.top, 52)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppPalette.sky.color.ignoresSafeArea(edges: [.top, .leading]))
    }
    
    private var bubble: some View {
        HStack(spacing: 8) {
            Text(viewModel.bubbleText)
                .font(AppFont.rounded(.title2))
                .foregroundStyle(AppPalette.ink.color)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("tutorial.bubble")
            Button {
                Task { await viewModel.replay() }
            } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(AppFont.rounded(.title2))
                    .foregroundStyle(AppPalette.skyDeep.color)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel(AccessibilityText.tutorialReplay)
            .accessibilityIdentifier("tutorial.replay")
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .background(AppPalette.white.color, in: RoundedRectangle(cornerRadius: AppRadius.large))
    }
    
    // MARK: - 下の地（選択肢・終わりのボタン）
    
    @ViewBuilder
    private var answers: some View {
        if viewModel.phase == .praise {
            finishButton
                .padding(24)
        } else {
            HStack(spacing: 12) {
                ForEach(viewModel.choices) { choice in
                    choiceCard(choice)
                }
            }
            .padding(24)
        }
    }
    
    private func choiceCard(_ choice: TutorialChoice) -> some View {
        Button {
            choose(choice)
        } label: {
            VStack(spacing: 6) {
                Text(choice.emoji)
                    .font(.system(size: 52))
                Text(choice.word)
                    .font(AppFont.rounded(.headline))
                    .foregroundStyle(AppPalette.ink.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 8)
            .frame(minWidth: 88)
            .background(AppPalette.white.color, in: RoundedRectangle(cornerRadius: AppRadius.medium))
            .appCardShadow()
        }
        .buttonStyle(.plain)
        .offset(x: shakingChoiceID == choice.id ? TutorialAnimation.shakeOffset(reduceMotion: reduceMotion) : 0)
        .accessibilityLabel(choice.word)
        .accessibilityIdentifier("tutorial.choice.\(choice.id)")
    }
    
    private var finishButton: some View {
        Button {
            if entry.startsGame {
                onPlay()
            }
            isPresented = false
        } label: {
            Text(entry.finishTitle)
                .font(AppFont.rounded(.title))
                .foregroundStyle(AppPalette.ink.color)
                .padding(.horizontal, 48)
                .padding(.vertical, 16)
                .background(AppPalette.sunny.color, in: RoundedRectangle(cornerRadius: AppRadius.medium))
                .appCardShadow()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tutorial.finish")
    }
    
    private var dismissButton: some View {
        Button {
            isPresented = false
        } label: {
            Image(systemName: "xmark")
                .font(AppFont.rounded(.headline))
                .foregroundStyle(AppPalette.ink.color)
                .frame(width: 44, height: 44)
                .background(AppPalette.white.color, in: Circle())
        }
        .padding(8)
        .accessibilityLabel(AccessibilityText.tutorialDismiss)
        .accessibilityIdentifier("tutorial.dismiss")
    }
    
    private func choose(_ choice: TutorialChoice) {
        // 場面はここで（メインで）変える。読み上げだけを後に回す
        guard viewModel.select(choice) else { return }
        if !choice.isCorrect {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.08).repeatCount(4, autoreverses: true)) {
                shakingChoiceID = choice.id
            }
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                shakingChoiceID = nil
            }
        }
        Task { await viewModel.replay() }
    }
}

#Preview {
    TutorialView(isPresented: .constant(true), entry: .firstLaunch)
}
