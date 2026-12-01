# #113 保護者ゲート Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** ホームの「設定」を押したら、漢数字のたし算に 0〜9 のボタンで正しく答えたときだけ設定画面に入れるようにする。

**Architecture:** 漢数字の書き方（`KanjiNumeral`）と、問題・入力・判定（`ParentalGateViewModel`）を View から切り離してユニットテストで固める。画面は `AppScreen` に `.parentalGate` を 1 つ足し、`ContentView` で「設定」→ゲート→設定画面とつなぐ（シートにしない）。

**Tech Stack:** SwiftUI・`@Observable`・Swift Testing（`@Test` / `#expect`）。Xcode のフォルダは同期グループなので、新しいファイルは置くだけでターゲットに入る。

**Spec:** `docs/superpowers/specs/2026-12-01-113-parental-gate-design.md`

## Global Constraints

- 方式は漢数字のたし算。答えは 0〜9 のボタンで入れる（4 択にしない）
- 設定を開くたびに毎回ゲートを出す（通ったことを覚えない）
- ゲートを開いたら「おうちのひとを よんでね」を読み上げる（`AudioService.speakText`）
- まちがえたら別の問題に替える。ホームへ戻るボタンを置く
- 漢数字は「十二」「二十」「九十九」の形（「一十」とは書かない）
- 文言は `Utils/AccessibilityText.swift` に置き、`AccessibilityTextTests` で確かめる（#34）
- 問題の文字は大きく、0〜9 のボタンは 44pt 以上。画面全体は `ContentView` の `appTextSizeLimit()` の下に入る（シートにしない）
- テストで `UserDefaults.standard` を触らない。読み上げは `RecordingSpeech`（`SoundButtonSpeechTests.swift`）で記録する
- Swift の空行のインデントを消さない（git hook が止める。止まったら `python3 scripts/check-blank-line-indent.py --fix`）

## Review Focus

1. まちがえた後の次の問題が、前と同じ式になる（乱数の偶然）→ 必ず違う式になる（Task 2 のテスト `wrongAnswerAlwaysChangesProblem`）
2. 3 けた以上を押し続ける → 3 けた目からは無視する（Task 2 `inputIsLimitedToTwoDigits`）
3. 何も入れずに「OK」→ 通らず、問題も替えない（Task 2 `emptySubmitDoesNothing`）
4. ホームへ戻って開き直す → 新しい問題・空の入力で始まり、もう一度読み上げる（Task 3 で View の `@State` を画面ごとに作る。Task 4 のシミュレータで確かめる）
5. iPhone SE・文字サイズ XXXL で、問題と 0〜9・消す・OK・もどるが 1 画面に収まる（Task 4 のスクショ）

---

### Task 1: 漢数字の書き方

**Files:**
- Create: `app/HiraganaMatchingGame/Utils/KanjiNumeral.swift`
- Test: `app/HiraganaMatchingGameTests/KanjiNumeralTests.swift`

**Interfaces:**
- Produces: `enum KanjiNumeral { static func string(for number: Int) -> String? }`。1〜99 は漢数字、それ以外は `nil`

- [ ] **Step 1: 失敗するテストを書く**（`@Suite("漢数字 (#113)")`）

```swift
@Test("代表の数") func samples() {
    #expect(KanjiNumeral.string(for: 1) == "一")
    #expect(KanjiNumeral.string(for: 9) == "九")
    #expect(KanjiNumeral.string(for: 10) == "十")
    #expect(KanjiNumeral.string(for: 12) == "十二")
    #expect(KanjiNumeral.string(for: 20) == "二十")
    #expect(KanjiNumeral.string(for: 28) == "二十八")
    #expect(KanjiNumeral.string(for: 99) == "九十九")
}
@Test("1〜99 の全件が、十の位・一の位の規則どおり") func allNumbers() {
    let digits = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
    for n in 1...99 {
        let tens = n / 10, ones = n % 10
        let expected = (tens == 0 ? "" : (tens == 1 ? "十" : digits[tens] + "十")) + digits[ones]
        #expect(KanjiNumeral.string(for: n) == expected, "n=\(n)")
    }
}
@Test("範囲の外は nil") func outOfRange() {
    #expect(KanjiNumeral.string(for: 0) == nil)
    #expect(KanjiNumeral.string(for: 100) == nil)
    #expect(KanjiNumeral.string(for: -1) == nil)
}
```

- [ ] **Step 2: 失敗を確かめる** — `cd app && xcodebuild test -scheme HiraganaMatchingGame -destination 'platform=iOS Simulator,id=<UDID>' -only-testing:HiraganaMatchingGameTests/KanjiNumeralTests > /tmp/… 2>&1`。期待: `KanjiNumeral` が見つからずビルド失敗
- [ ] **Step 3: `KanjiNumeral.string(for:)` を実装する**
- [ ] **Step 4: 通ることを確かめる** — 同じコマンドの後、`xcrun xcresulttool get test-results summary --path <xcresult>` で **実行件数 3・失敗 0**（0 件なら未確認として扱い、`-only-testing` の書き方を直す）
- [ ] **Step 5: コミット** — `git add app/HiraganaMatchingGame/Utils/KanjiNumeral.swift app/HiraganaMatchingGameTests/KanjiNumeralTests.swift` → `feat: 漢数字の書き方を足す（#113）`

### Task 2: ゲートの問題・入力・判定と文言

**Files:**
- Create: `app/HiraganaMatchingGame/ViewModels/ParentalGateViewModel.swift`
- Modify: `app/HiraganaMatchingGame/Utils/AccessibilityText.swift`（末尾に追加）
- Test: `app/HiraganaMatchingGameTests/ParentalGateViewModelTests.swift`、`app/HiraganaMatchingGameTests/AccessibilityTextTests.swift`（追加）

**Interfaces:**
- Consumes: `KanjiNumeral.string(for:)`（Task 1）
- Produces:
  - `struct ParentalGateProblem: Equatable { let lhs: Int; let rhs: Int; var answer: Int { lhs + rhs } }`
  - `@Observable final class ParentalGateViewModel`
    - `init(audioService: AudioService, makeOperands: @escaping () -> (Int, Int) = ParentalGateViewModel.randomOperands)`
    - `static func randomOperands() -> (Int, Int)` — `lhs` は 11...19、`rhs` は 2...9（答えは 13〜28 の 2 けた）
    - `private(set) var problem: ParentalGateProblem`、`private(set) var input: String`、`private(set) var showsWrongMessage: Bool`
    - `func tapDigit(_ digit: Int)`（0...9。2 けたまで）、`func deleteDigit()`、`func submit() -> Bool`（正解で `true`。不正解は `false` で、入力を空にし、`showsWrongMessage = true`、前と違う式に替える。入力が空なら何もせず `false`）、`func announce() async`（`AccessibilityText.parentalGatePrompt` を読み上げる）
  - `AccessibilityText` に追加:
    - `static let parentalGatePrompt = "おうちのひとを よんでね"`
    - `static func parentalGateQuestion(lhs: Int, rhs: Int) -> String` → `"十二 たす 七 は？"` の形（数は `KanjiNumeral`）
    - `static let parentalGateWrong = "ちがいます。べつの もんだいです"`
    - `static let parentalGateDelete = "消す"`、`static let parentalGateSubmit = "OK"`

- [ ] **Step 1: 失敗するテストを書く**（`@Suite("保護者ゲート (#113)")`）。`makeOperands` には決まった並びを返すクロージャを渡す。`AudioService.createForTesting(audioManager: AudioManager(isTestMode: true, speech: RecordingSpeech()))` を使う
  - `correctAnswerPasses`: 演算子 (12, 7) → `tapDigit(1)`・`tapDigit(9)` → `submit() == true`
  - `wrongAnswerAlwaysChangesProblem`: 並び (12, 7), (12, 7), (13, 5) → `tapDigit(2)`・`submit() == false`、`problem == ParentalGateProblem(lhs: 13, rhs: 5)`、`input == ""`、`showsWrongMessage == true`
  - `inputIsLimitedToTwoDigits`: `tapDigit(1)`・`tapDigit(9)`・`tapDigit(5)` → `input == "19"`
  - `deleteRemovesLastDigit`: `tapDigit(1)`・`tapDigit(9)`・`deleteDigit()` → `input == "1"`。空で `deleteDigit()` しても `""`
  - `emptySubmitDoesNothing`: 何も入れず `submit() == false`、`problem` は (12, 7) のまま、`showsWrongMessage == false`
  - `randomOperandsStayInRange`: `randomOperands()` を 200 回呼び、`lhs` は 11...19、`rhs` は 2...9
  - `announceSpeaksPrompt`: `await announce()` → `speech.calls == ["text:おうちのひとを よんでね"]`
  - `AccessibilityTextTests` に `parentalGateQuestion`: `parentalGateQuestion(lhs: 12, rhs: 7) == "十二 たす 七 は？"`、`(lhs: 19, rhs: 9) == "十九 たす 九 は？"`
- [ ] **Step 2: 失敗を確かめる** — `-only-testing:HiraganaMatchingGameTests/ParentalGateViewModelTests -only-testing:HiraganaMatchingGameTests/AccessibilityTextTests`。期待: 型が見つからずビルド失敗
- [ ] **Step 3: 実装する** — 違う式に替えるのは、`makeOperands` を前と違う組が出るまで呼び直す。`announce()` は `audioService.speakText(_, slowly: false)`
- [ ] **Step 4: 通ることを確かめる** — xcresult で実行件数（新しい 7 件 + AccessibilityText 全件）・失敗 0
- [ ] **Step 5: コミット** — `feat: 保護者ゲートの問題と判定を足す（#113）`

### Task 3: ゲートの画面と、設定への導線

**Files:**
- Create: `app/HiraganaMatchingGame/Views/Settings/ParentalGateView.swift`
- Modify: `app/HiraganaMatchingGame/ContentView.swift`（`AppScreen` に `case parentalGate`、`onSettingsPressed` の行き先、`switch` に `.parentalGate`）
- Modify: `CLAUDE.md`（「実装の注意」に 1 行）

**Interfaces:**
- Consumes: `ParentalGateViewModel`・`AccessibilityText.parentalGate*`（Task 2）
- Produces: `struct ParentalGateView: View { init(audioService: AudioService, onPassed: @escaping () -> Void, onCancel: @escaping () -> Void) }`

- [ ] **Step 1: `ParentalGateView` を書く** — `@State private var viewModel` を `init` で作る（画面に来るたびに新しい問題）。上から: 見出し `parentalGatePrompt`、問題 `parentalGateQuestion`（大きな文字）、入力の表示、まちがいの文、0〜9 のボタン（3×3＋0）と「消す」「OK」、左上に `AccessibilityText.back` のもどるボタン。`.task { await viewModel.announce() }`。`submit()` が `true` なら `onPassed()`
- [ ] **Step 2: `ContentView` をつなぐ** — `onSettingsPressed: { currentScreen = .parentalGate }`。`.parentalGate` で `ParentalGateView(audioService: audioService ?? .shared, onPassed: { currentScreen = .settings }, onCancel: { currentScreen = .levelSelection })`
- [ ] **Step 3: CLAUDE.md に 1 行足す** — 「設定画面は保護者ゲート（`ParentalGateView`、漢数字のたし算）の奥にある（#113）。#14 の広告はこの奥にだけ出す。UI テストで設定画面に入るときはゲートに答える必要がある」
- [ ] **Step 4: ビルドと lint** — `cd app && xcodebuild build -scheme HiraganaMatchingGame -destination 'generic/platform=iOS Simulator'` が成功。リポジトリのルートで `swiftlint lint --strict` と `swiftformat --lint .` が新規違反 0
- [ ] **Step 5: 全ユニットテスト** — xcresult で実行件数が main の 223 件より Task 1〜2 の分だけ増え、失敗 0
- [ ] **Step 6: コミット** — `feat: 設定の手前に保護者ゲートを置く（#113）`

### Task 4: シミュレータで見た目を確かめる

**Files:**
- Create（使い捨て。コミットしない）: `app/HiraganaMatchingGameUITests/ParentalGateCaptureTests.swift`

- [ ] **Step 1: 使い捨ての XCUITest を書く** — 起動 →「設定」をタップ → ゲートを撮る → 画面の問題の文字を読んで答えを入れ「OK」→ 設定画面を撮る。もう一度ホームへ戻り「設定」→ 違う答えで「OK」→ まちがいの文と新しい問題を撮る →「もどる」でホームを撮る。撮影は `XCTAttachment(screenshot:)`
- [ ] **Step 2: 3 通りで回す** — iPhone 17（標準）、iPhone SE（標準）、iPhone SE（`-UIPreferredContentSizeCategoryName UICTContentSizeCategoryXXXL`）。`xcresulttool export attachments` で画像を取り出して見る
- [ ] **Step 3: Review Focus 4・5 を確かめる** — 開き直すと問題が替わる。SE・XXXL で全部のボタンが 1 画面に収まり、文字が「…」で切れない。収まらなければ Task 3 に戻ってレイアウトを直す
- [ ] **Step 4: #129 の残り** — 同じ回で、ゲームの終わりの画面と、まちがえた瞬間の画面が撮れたら #129 にコメントする。撮れなかったら「未確認のまま」と書く
- [ ] **Step 5: 片付け** — 使い捨てのテストを消す。`xcrun simctl terminate` とシミュレータの `shutdown`（BGM が鳴り続けるため）。`git status` で残りがないこと

### Task 5: PR

- [ ] **Step 1: push と PR** — 本文に受け入れ条件 6 つと確かめた結果、スクショ（SE・XXXL）。`Closes #113`（受け入れ条件はすべてマージ前に確かめられる）。`Refs #14, #139`
- [ ] **Step 2: CI** — `gh run list --branch feat/113-parental-gate --workflow test.yml` で全コミットの run を見る。ログの `Test run with N tests` で件数を確かめる。`version-check` が緑（1.0.5）
- [ ] **Step 3: マージは PO に聞く**（closed 質問。Claude が試すなら 1 回だけ）
