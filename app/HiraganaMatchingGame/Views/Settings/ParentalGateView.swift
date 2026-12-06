import SwiftUI

/// 設定画面の手前の保護者ゲート（漢数字のたし算。#113）
/// 画面に来るたびに新しい ViewModel を作るので、毎回新しい問題で始まる
struct ParentalGateView: View {
    @State private var viewModel: ParentalGateViewModel
    private let onPassed: () -> Void
    private let onCancel: () -> Void

    private let keypadRows: [[Int]] = [[1, 2, 3], [4, 5, 6], [7, 8, 9]]

    init(audioService: AudioService, onPassed: @escaping () -> Void, onCancel: @escaping () -> Void) {
        _viewModel = State(initialValue: ParentalGateViewModel(audioService: audioService))
        self.onPassed = onPassed
        self.onCancel = onCancel
    }

    var body: some View {
        // ロックの残り秒数を 1 秒ごとに描き直す（ロックの状態は UserDefaults にあり、Observation では追えない。#143）
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let lockSeconds = viewModel.remainingLockSeconds()
            // 縦向きでは中央に置き、横向きの iPhone のように収まらないときだけスクロールする（#113 のレビュー）
            ViewThatFits(in: .vertical) {
                content(lockSeconds: lockSeconds)
                ScrollView {
                    content(lockSeconds: lockSeconds)
                }
            }
        }
        // 画面の背景と文字の色（#74 PR6）。中身の大きさのまま塗ると上下が白く残るので、画面いっぱいに広げてから塗る
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(AppPalette.ink.color)
        .background(AppPalette.skyLight.color.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: onCancel) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .foregroundStyle(AppPalette.ink.color)
                }
                .accessibilityLabel(AccessibilityText.back)
            }
        }
        .task {
            await viewModel.announce()
        }
    }

    private func content(lockSeconds: Int) -> some View {
        VStack(spacing: 16) {
            Text(AccessibilityText.parentalGatePrompt)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text(AccessibilityText.parentalGateQuestion(lhs: viewModel.problem.lhs, rhs: viewModel.problem.rhs))
                .font(.largeTitle.bold())
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            Text(viewModel.input.isEmpty ? " " : viewModel.input)
                .font(.largeTitle.monospacedDigit())
                .frame(minWidth: 120, minHeight: 56)
                .background {
                    RoundedRectangle(cornerRadius: AppRadius.small)
                        .fill(AppPalette.white.color)
                        .stroke(AppPalette.ink.color.opacity(0.3), lineWidth: 1)
                }
                .accessibilityLabel(AccessibilityText.parentalGateAnswerLabel)
                .accessibilityValue(viewModel.input)

            Text(message(lockSeconds: lockSeconds))
                .font(.callout)
                .foregroundStyle(AppPalette.error.color)
                .multilineTextAlignment(.center)

            keypad
                .disabled(lockSeconds > 0)
                .opacity(lockSeconds > 0 ? 0.4 : 1)
        }
        .padding()
        .frame(maxWidth: .infinity)
    }

    private var keypad: some View {
        VStack(spacing: 10) {
            ForEach(keypadRows, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { digit in
                        digitButton(digit)
                    }
                }
            }
            HStack(spacing: 10) {
                keyButton(AccessibilityText.parentalGateDelete) { viewModel.deleteDigit() }
                digitButton(0)
                keyButton(AccessibilityText.parentalGateSubmit) {
                    let hadInput = !viewModel.input.isEmpty
                    if viewModel.submit() {
                        onPassed()
                    } else if hadInput {
                        AccessibilityNotification.Announcement(viewModel.wrongAnnouncement()).post()
                    }
                }
            }
        }
    }

    private func message(lockSeconds: Int) -> String {
        if lockSeconds > 0 {
            return AccessibilityText.parentalGateLocked(seconds: lockSeconds)
        }
        return viewModel.showsWrongMessage ? AccessibilityText.parentalGateWrong : " "
    }

    private func digitButton(_ digit: Int) -> some View {
        keyButton(String(digit)) { viewModel.tapDigit(digit) }
    }

    private func keyButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.title2.bold())
                .frame(width: 72, height: 56)
                // 影は形だけに付ける（中の文字に影を乗せない。#74 PR6）
                .background {
                    RoundedRectangle(cornerRadius: AppRadius.medium)
                        .fill(AppPalette.white.color)
                        .appCardShadow()
                }
        }
        .buttonStyle(.plain)
    }
}
