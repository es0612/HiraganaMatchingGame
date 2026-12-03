# #143 保護者ゲートの後追い（ロック・VoiceOver）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> ステータス: in-progress（2026-12-03）

**Goal:** 保護者ゲートで 3 回続けてまちがえたら 30 秒待たせ、#113 のレビューで残った Minor 5 件を直す。あわせて #129 の残り 2 項目をシミュレータで撮る。

**Architecture:** まちがいの回数とロックの終わる時刻を `ParentalGateLockStore`（UserDefaults を注入）に持つ。ゲートの画面は開くたびに ViewModel を作り直すため、メモリだけに持つと「戻る → 開き直す」でロックが外れる。ViewModel は時計（`now`）を注入し、ロック中は入力と OK を受け付けない。View は 1 秒ごとに残り秒数を描き直す。

**Tech Stack:** SwiftUI・Observation（`@Observable`）・Swift Testing・XCUITest（撮影用の一時テストだけ）

**Spec:** Issue #143 の本文と、PO 判断コメント（2026-12-03「3 回続けてまちがえたら 30 秒待たせる。問題の範囲は広げない」）

## Global Constraints

- 3 回**続けて**まちがえたら 30 秒ロック。問題の範囲（十一〜十九 たす 二〜九）は変えない（PO 判断 2026-12-03）
- 設定を開くたびにゲートを出し、通ったことは覚えない（#113 の仕様のまま）。覚えるのは「まちがいの回数」と「ロックの終わる時刻」だけ
- 読み上げ文・画面の文言は `Utils/AccessibilityText.swift` に置き、`AccessibilityTextTests` で文言を確かめる（CLAUDE.md）
- テストは `UserDefaults(suiteName: UUID().uuidString)!` を渡し、`UserDefaults.standard` を触らない（CLAUDE.md）
- 新しい画面の状態は、縦向きの SE・XXXL・横向きの SE で全部のボタンが押せるかを確かめる（CLAUDE.md、#113 の教訓）
- 空行のインデントは既存ファイルの書き方に合わせる（git hook が止める。止まったら `python3 scripts/check-blank-line-indent.py --fix`）

## Claude が決めたこと（PO が取り消せる）

- 連続の回数はゲートを閉じても数え続ける（2 回まちがえて戻り、開き直して 1 回まちがえるとロック）。正解したら 0 に戻す
- ロック中の文言: 「まちがいが つづいたので、N びょう まってね」（N は残りの秒数）
- ロックが明けたら回数は 0 から数え直す

## Review Focus

1. ロック中に「戻る」→ 開き直しても、ロックが続く（新しい ViewModel が同じ store を読む）→ Task 1 のテスト `lockSurvivesReopening`
2. ロックが明けたあと、また 3 回まちがえると 2 回目のロックがかかる（2 周目）→ Task 1 のテスト `lockAgainAfterExpiry`
3. ロック中に正しい答えを押しても通らない・入力も増えない → Task 1 のテスト `inputIgnoredWhileLocked`
4. 端末の時計を戻して `lockedUntil` が 30 秒より先に見えても、待つのは最長 30 秒 → Task 1 のテスト `lockNeverExceedsDuration`
5. ロックの文（長い）が出ても、横向きの SE・XXXL でボタンと文が画面に収まる → Task 3 の撮影の手順

---

### Task 1: ロック（store と ViewModel）

**Files:**
- Create: `app/HiraganaMatchingGame/ViewModels/ParentalGateLockStore.swift`
- Modify: `app/HiraganaMatchingGame/ViewModels/ParentalGateViewModel.swift`
- Modify: `app/HiraganaMatchingGame/Utils/AccessibilityText.swift`（ロックの文）
- Test: `app/HiraganaMatchingGameTests/ParentalGateViewModelTests.swift`、`AccessibilityTextTests.swift`

**Interfaces:**
- Produces:
  - `final class ParentalGateLockStore { init(userDefaults: UserDefaults = .standard); var consecutiveWrongCount: Int { get set }; var lockedUntil: Date? { get set } }`（キーは `ParentalGate.consecutiveWrongCount` / `ParentalGate.lockedUntil`）
  - `ParentalGateViewModel.init(audioService:lockStore:now:makeOperands:)`（`lockStore` の既定は `ParentalGateLockStore()`、`now` の既定は `Date.init`）
  - `static let maxConsecutiveWrong = 3`、`static let lockDuration: TimeInterval = 30`
  - `func remainingLockSeconds() -> Int`（切り上げ。ロックなし・明けたら 0。明けていたら store の `lockedUntil` を nil に戻す）
  - `var isLocked: Bool`（`remainingLockSeconds() > 0`）
  - `AccessibilityText.parentalGateLocked(seconds: Int) -> String` = `"まちがいが つづいたので、\(seconds) びょう まってね"`

- [ ] **Step 1: 失敗するテストを書く**（`makeViewModel` に `store:` と `clock:` を足す。時計はテスト内の可変の `Date` を返す closure）
  - `lockAfterThreeWrong`: 3 回まちがえる → `isLocked == true`、`remainingLockSeconds() == 30`。2 回では `isLocked == false`
  - `correctResetsCount`: 2 回まちがえ → 正解 → 2 回まちがえ → `isLocked == false`
  - `inputIgnoredWhileLocked`: ロック中に `tapDigit(1)` → `input.isEmpty`、正しい答えを入れようとしても `submit() == false`
  - `lockExpiresAfter30Seconds`: 時計を 29 秒進める → `remainingLockSeconds() == 1`。30 秒進める → `isLocked == false`、入力できる
  - `lockSurvivesReopening`: 同じ store で 3 回まちがえ → 同じ store で新しい ViewModel を作る → `isLocked == true`
  - `countSurvivesReopening`: 2 回まちがえ → 新しい ViewModel（同じ store）で 1 回まちがえ → `isLocked == true`
  - `lockAgainAfterExpiry`: ロック → 30 秒進める → 2 回まちがえても `isLocked == false`、3 回目で `isLocked == true`
  - `lockNeverExceedsDuration`: store の `lockedUntil` を `now + 3600` にする → `remainingLockSeconds() == 30`
  - `AccessibilityTextTests`: `parentalGateLocked(seconds: 30) == "まちがいが つづいたので、30 びょう まってね"`
- [ ] **Step 2: 失敗を確かめる**（テストの実行は CLAUDE.md の UDID 指定。`-only-testing:HiraganaMatchingGameTests/ParentalGateViewModelTests`。結果は `xcresulttool get test-results summary` で読み、実行件数が 0 でないこと）。期待: ビルドエラー（`lockStore` がない）
- [ ] **Step 3: 実装する**。`submit()` のまちがいで回数を足し、3 に達したら `lockedUntil = now() + 30`・回数 0。`remainingLockSeconds()` は `min(lockedUntil - now, lockDuration)` を切り上げる
- [ ] **Step 4: 通ることを確かめる**（同じコマンド。既存の 7 件も通る）
- [ ] **Step 5: コミット** `feat: 保護者ゲートで 3 回続けてまちがえたら 30 秒待たせる（#143）`

### Task 2: Minor（ViewModel・漢数字のテスト）

**Files:**
- Modify: `app/HiraganaMatchingGame/ViewModels/ParentalGateViewModel.swift`
- Modify: `app/HiraganaMatchingGame/Services/AudioService.swift`、`Services/Audio/AudioManager.swift`（`stopSpeaking()` を足す）
- Modify: `app/HiraganaMatchingGame/Utils/AccessibilityText.swift`（入力欄のラベル）
- Test: `ParentalGateViewModelTests.swift`、`KanjiNumeralTests.swift`、`SoundButtonSpeechTests.swift`（`RecordingSpeech` に `stopCount`）、`AccessibilityTextTests.swift`

**Interfaces:**
- Consumes: Task 1 の ViewModel
- Produces:
  - `AudioService.stopSpeaking()` → `AudioManager.stopSpeaking()` → `speechSynthesizer.stopSpeaking()`（BGM・効果音は止めない）
  - `func wrongAnnouncement() -> String`（ロック中なら `parentalGateLocked(seconds:)`、そうでなければ `parentalGateWrong`）
  - `AccessibilityText.parentalGateAnswerLabel = "こたえ"`

- [ ] **Step 1: 失敗するテストを書く**
  - `typingClearsWrongMessage`: まちがえる → `tapDigit(1)` → `showsWrongMessage == false`
  - `nextProblemGivesUpAfterRetries`: 同じ組しか返さない乱数で、まちがえても `submit()` が返ってくる（止まらない）
  - `passingStopsSpeech`: 正解 → `speech.stopCount == 1`
  - `wrongAnnouncementText`: 1 回まちがえ → `parentalGateWrong`。3 回目 → `parentalGateLocked(seconds: 30)`
  - `KanjiNumeralTests.samples` に `十一`（11）と `九十`（90）
  - `AccessibilityTextTests`: `parentalGateAnswerLabel == "こたえ"`
- [ ] **Step 2: 失敗を確かめる**（期待: `stopCount` などがなくビルドエラー、`typingClearsWrongMessage` が失敗。`nextProblemGivesUpAfterRetries` は今のコードでは終わらないので、Step 1 では書かず Step 3 の後に足す）
- [ ] **Step 3: 実装する**。`nextProblem` は最大 10 回試し、全部同じなら最後の候補をそのまま使う。正解で `audioService.stopSpeaking()`。`tapDigit`・`deleteDigit` で `showsWrongMessage = false`
- [ ] **Step 4: 通ることを確かめる**（`ParentalGateViewModelTests`・`KanjiNumeralTests`・`AccessibilityTextTests`・`SoundButtonSpeechTests`）
- [ ] **Step 5: コミット** `fix: 保護者ゲートの Minor（読み上げの停止・文の消え方・問題の選び直し）（#143）`

### Task 3: 画面（ロックの表示・VoiceOver）と見た目の確認

**Files:**
- Modify: `app/HiraganaMatchingGame/Views/Settings/ParentalGateView.swift`

**Interfaces:**
- Consumes: Task 1・2 の `isLocked`・`remainingLockSeconds()`・`wrongAnnouncement()`・`parentalGateAnswerLabel`

- [ ] **Step 1: 実装する**
  - 全体を `TimelineView(.periodic(from: .now, by: 1))` で包み、ロック中は赤い文の位置に `parentalGateLocked(seconds:)` を出す。ロック中はキーを `.disabled(true)` にして薄くする
  - 入力欄: `.accessibilityLabel(AccessibilityText.parentalGateAnswerLabel)`・`.accessibilityValue(viewModel.input)`
  - OK でまちがえたら `AccessibilityNotification.Announcement(viewModel.wrongAnnouncement()).post()`
- [ ] **Step 2: ビルドと全ユニットテスト**（`-only-testing:HiraganaMatchingGameTests`。実行件数を読む）
- [ ] **Step 3: シミュレータで撮る**（一時的な XCUITest。ゲートの問題を読み、わざと 3 回まちがえてロックの画面を撮る）。縦向きの SE・XXXL、横向きの SE の 3 枚。全部のキーと文が画面内にあること。撮ったらテストは消す
- [ ] **Step 4: 2 周目**: 同じ一時テストで「戻る」→ もう一度設定を開き、ロックの文が出たままであることを撮る
- [ ] **Step 5: コミット** `feat: ロック中の残り秒数を出し、入力欄とまちがいの文を VoiceOver で読む（#143）`

### Task 4: #129 の残り 2 項目を撮る（コードは変えない）

- [ ] **Step 1**: 一時的な XCUITest でレベル 1 を遊び、(1) わざとまちがえた瞬間（❌💔😢 の粒が降らないこと）(2) 最後まで答えた後の終わりの画面（見出しと紙吹雪の重なり）を撮る。正解のカードは、まちがえた後のラベル「…の絵、こたえ」で見分ける
- [ ] **Step 2**: `xcresulttool export attachments` で取り出して目で見る。一時テストは消す
- [ ] **Step 3**: #129 に事実（撮った端末・見えたもの）をコメントし、close するかは PO に聞く

### Task 5: 記録と PR

- [ ] **Step 1**: CLAUDE.md の保護者ゲートの行に「まちがいの回数とロックの終わる時刻だけは UserDefaults で覚える（#143）」を足す。`grep -n "#143\|#113" CLAUDE.md` で古い記述がないか見る
- [ ] **Step 2**: lint（ルートから `swiftformat .`・`swiftlint --strict`）
- [ ] **Step 3**: PR を作る（`Closes #143`。#129 は `Refs`）。CI の `test` が一覧に出て pass になり、`Test run with N tests` の件数を読んでからマージを聞く
