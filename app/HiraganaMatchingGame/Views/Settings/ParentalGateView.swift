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
        // 縦向きでは中央に置き、横向きの iPhone のように収まらないときだけスクロールする（#113 のレビュー）
        ViewThatFits(in: .vertical) {
            content
            ScrollView {
                content
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: onCancel) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .foregroundStyle(.primary)
                }
                .accessibilityLabel(AccessibilityText.back)
            }
        }
        .task {
            await viewModel.announce()
        }
    }

    private var content: some View {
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
                .background(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary, lineWidth: 1))
                .accessibilityLabel(viewModel.input)

            Text(viewModel.showsWrongMessage ? AccessibilityText.parentalGateWrong : " ")
                .font(.callout)
                .foregroundStyle(.red)

            keypad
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
                    if viewModel.submit() {
                        onPassed()
                    }
                }
            }
        }
    }

    private func digitButton(_ digit: Int) -> some View {
        keyButton(String(digit)) { viewModel.tapDigit(digit) }
    }

    private func keyButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.title2.bold())
                .frame(width: 72, height: 56)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.blue.opacity(0.12)))
        }
        .buttonStyle(.plain)
    }
}
