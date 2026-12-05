# #74 PR1 デザインの土台（色・形・文字・明るい表示）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 新しい絵柄（B ポップ）の色・角丸・影・文字の共通定義を作り、アプリを明るい表示に固定して、PR2〜PR6 が使う土台を main に入れる。

**Architecture:** `app/HiraganaMatchingGame/DesignSystem/` に共通定義を置く。色は 16 進の値を持つ `PaletteColor` で定義し、コントラスト比は SwiftUI を使わない純粋な関数で計算してユニットテストで確かめる。明るい表示への固定は `appTextSizeLimit()` と同じく View の修飾子 1 つにまとめ、画面のいちばん外側とシートの中身に付ける。既存の画面の色は、この PR では変えない（PR2〜PR6 で置き換える）。

**Tech Stack:** SwiftUI / Swift Testing / xcodebuild（iOS Simulator）/ SwiftLint・SwiftFormat

**Spec:** `docs/superpowers/specs/2026-12-05-74-kid-friendly-redesign-design.md`

## Global Constraints

- PR は main に向けて出す（PR1 だけは単独でリリースしてよい。設計書 5 章）。PR 本文は `Refs #74`（`Closes` / `Fixes` は書かない）。
- 色はグラデーションを使わない。値は設計書 4.1 の表から取り、PR1 で確定する（下の Task 1 の値）。
- 文字と背景の組み合わせはコントラスト比 4.5:1 以上（大きな文字は 3:1 以上）。
- 文字は SF Rounded の太字（`design: .rounded`）。角丸は大・中・小の 3 段階。影は 1 種類（下方向・ぼかしが少ない）。
- 明るい表示に固定する（ダークモードに追従しない）。文字サイズの上限 XXXL（`appTextSizeLimit()`）は変えない。
- 新しいファイルは `app/HiraganaMatchingGame/` 以下に置けば、Xcode のフォルダ同期で自動的にターゲットに入る（pbxproj を手で触らない）。
- Swift の空行のインデントを消さない（`scripts/git-hooks/pre-commit`。止まったら `python3 scripts/check-blank-line-indent.py --fix`）。
- テストで `UserDefaults.standard` を触らない。

## Review Focus

1. **端末がダークモードのまま、設定画面から 2 回目のチュートリアルを開く** → 1 回目（起動直後のシート）と同じく明るく出る。シートは環境を引き継がないことがあり、2 つの入口（`ContentView` と `SettingsView`）がある。→ Task 3 の Step 5 で 2 つの入口を両方撮る。
2. **端末がダークモードで起動したときのスプラッシュ（`LaunchView`）** → 明るい表示のピンク〜オレンジのグラデーションで出る（`LaunchView` は `NavigationStack` の外にあるので、`NavigationStack` に付けるだけでは効かない）。→ Task 3 の Step 5 で撮る。
3. **明るい表示に固定した後も、文字サイズの上限 XXXL が効いている** → AX サイズを指定しても XXXL で止まる。→ Task 3 の Step 6。
4. **白い文字を `sky` の上に置く** → コントラスト比が 2.56 で基準に届かない。ボタンの背景は `skyDeep` を使う。→ Task 1 のテスト `whiteOnSkyFailsSoButtonsUseSkyDeep` で、`sky` の上の白が基準に届かないこと自体を固定し、PR2 以降で誤って使わないよう `design-system.md` に書く（Task 4）。
5. **アプリの途中でダークモードに切り替える**（コントロールセンターから） → 表示は明るいまま。→ Task 3 の Step 5 で、起動後に `simctl ui appearance dark` を実行してから撮る。

---

### Task 0: Gemini の絵を商用で使ってよいかを確かめる（コードなし）

設計書 8 章で「PR1 の前に」と決めた確認。PR2〜PR5 がキャラの画像を前提にしているため、使えないと分かったら PR1 に進まず止める。

**Files:**
- Modify: `docs/superpowers/specs/2026-12-05-74-kid-friendly-redesign-design.md`（8 章の 1 行目）

- [ ] **Step 1:** Google の Gemini アプリの利用規約と、生成 AI の追加規約の原文を読む。WebFetch ではなく、Chrome の `get_page_text` か `curl -sL` で原文を取る（要約で条件が落ちるため）。読むのは「生成したコンテンツの所有権・商用利用・アプリのアイコンやストアへの掲載」に当たる箇所。
- [ ] **Step 2:** 8 章の「未確認」の行を、確かめた結果（規約の URL・該当箇所の要約・確かめた日）に書き換える。どちらとも読めるときは「どちらとも読める」とそのまま書く。
- [ ] **Step 3: 判断**
  - 使えると読める → Task 1 へ進む。
  - 使えない／どちらとも読める → ここで止め、PO に AskUserQuestion で聞く（選択肢: 規約の範囲で使う／SwiftUI の図形で描く／人に頼む／キャラなし）。
- [ ] **Step 4: Commit**

```bash
git add docs/superpowers/specs/2026-12-05-74-kid-friendly-redesign-design.md
git commit -m "docs: Gemini の絵の商用利用の条件を確かめた結果を書く（#74）"
```

---

### Task 1: 色の定義とコントラスト比の計算

**Files:**
- Create: `app/HiraganaMatchingGame/DesignSystem/AppPalette.swift`
- Create: `app/HiraganaMatchingGame/DesignSystem/ContrastRatio.swift`
- Test: `app/HiraganaMatchingGameTests/AppPaletteTests.swift`

**Interfaces:**
- Produces:
  - `struct PaletteColor: Equatable { let hex: UInt32; var color: Color }`（`color` は `hex` から作る sRGB の `Color`）
  - `enum AppPalette` の static プロパティ（すべて `PaletteColor`）:
    `sky = 0x3FA9F5`、`skyLight = 0xE6F4FE`、`skyDeep = 0x1A6FC0`、`sunny = 0xFFD54A`、`ink = 0x1E2A5A`、`cheek = 0xFF8FA3`、`white = 0xFFFFFF`、`success = 0x1E7F45`、`error = 0xC93545`
  - `enum ContrastRatio { static func between(_ a: PaletteColor, _ b: PaletteColor) -> Double }`（WCAG 2.x の相対輝度による比。1.0〜21.0）
  - `ContrastRatio.normalTextMinimum = 4.5`、`ContrastRatio.largeTextMinimum = 3.0`

- [ ] **Step 1: 失敗するテストを書く**（`AppPaletteTests.swift`。Swift Testing の `@Test` と `#expect`）

```swift
@Test("黒と白のコントラスト比は 21、同じ色どうしは 1")
func referenceValues() {
    #expect(abs(ContrastRatio.between(PaletteColor(hex: 0x000000), AppPalette.white) - 21.0) < 0.01)
    #expect(abs(ContrastRatio.between(AppPalette.sky, AppPalette.sky) - 1.0) < 0.01)
}

@Test("ふつうの文字に使う組み合わせは 4.5 以上")
func normalTextPairsPass() {
    let pairs: [(PaletteColor, PaletteColor)] = [
        (AppPalette.ink, AppPalette.white), (AppPalette.ink, AppPalette.skyLight),
        (AppPalette.ink, AppPalette.sunny), (AppPalette.ink, AppPalette.sky),
        (AppPalette.ink, AppPalette.cheek), (AppPalette.white, AppPalette.skyDeep),
        (AppPalette.white, AppPalette.success), (AppPalette.white, AppPalette.error)
    ]
    for (text, background) in pairs {
        #expect(ContrastRatio.between(text, background) >= ContrastRatio.normalTextMinimum)
    }
}

@Test("sky の上の白い文字は大きな文字の基準にも届かない。ボタンの背景は skyDeep を使う")
func whiteOnSkyFailsSoButtonsUseSkyDeep() {
    #expect(ContrastRatio.between(AppPalette.white, AppPalette.sky) < ContrastRatio.largeTextMinimum)
}

@Test("比は色の順番によらない")
func ratioIsSymmetric() {
    #expect(ContrastRatio.between(AppPalette.ink, AppPalette.sunny) == ContrastRatio.between(AppPalette.sunny, AppPalette.ink))
}
```

- [ ] **Step 2: 失敗を確かめる**

UDID を選ぶ: `xcrun simctl list devices available | grep iPhone`（以降 `<UDID>`）

Run（`app/` から）: `xcodebuild test -project HiraganaMatchingGame.xcodeproj -scheme HiraganaMatchingGame -destination 'platform=iOS Simulator,id=<UDID>' -only-testing:HiraganaMatchingGameTests/AppPaletteTests -resultBundlePath /tmp/pr1-t1-red.xcresult > /tmp/pr1-t1-red.log 2>&1; echo $?`
Expected: 0 以外（`cannot find 'ContrastRatio' in scope` でビルドが止まる）

- [ ] **Step 3: 実装する**

`PaletteColor.color` は `Color(.sRGB, red:green:blue:)` に 0〜1 の値を渡す。`ContrastRatio.between` は各チャンネルを `c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)` で直線化し、`L = 0.2126R + 0.7152G + 0.0722B`、比 `(明るい方 + 0.05) / (暗い方 + 0.05)`。

- [ ] **Step 4: 通ることを確かめる**

Run: Step 2 と同じコマンド（`-resultBundlePath` は `/tmp/pr1-t1-green.xcresult`）→ `xcrun xcresulttool get test-results summary --path /tmp/pr1-t1-green.xcresult`
Expected: `passedTests` が 4、`failedTests` が 0（0 件実行なら未確認として扱い、`-only-testing` の指定を直す）

- [ ] **Step 5: Commit**

```bash
git add app/HiraganaMatchingGame/DesignSystem/AppPalette.swift app/HiraganaMatchingGame/DesignSystem/ContrastRatio.swift app/HiraganaMatchingGameTests/AppPaletteTests.swift
git commit -m "feat: 新しい絵柄の色とコントラスト比の計算を足す（#74）"
```

---

### Task 2: 角丸・影・文字の共通定義

**Files:**
- Create: `app/HiraganaMatchingGame/DesignSystem/AppShape.swift`
- Create: `app/HiraganaMatchingGame/DesignSystem/AppTypography.swift`
- Test: `app/HiraganaMatchingGameTests/AppShapeTests.swift`

**Interfaces:**
- Consumes: `AppPalette.ink`（Task 1）
- Produces:
  - `enum AppRadius { static let large: CGFloat = 28; static let medium: CGFloat = 18; static let small: CGFloat = 12 }`
  - `extension View { func appCardShadow() -> some View }`（色 `AppPalette.ink.color.opacity(0.18)`、`radius: 2`、`x: 0`、`y: 4`）
  - `enum AppFont { static func rounded(_ style: Font.TextStyle) -> Font }`（`.system(style, design: .rounded, weight: .bold)`。Dynamic Type に追従させるため、固定の `size:` は使わない）

- [ ] **Step 1: 失敗するテストを書く**

```swift
@Test("角丸は大・中・小の 3 段階で、大きい順に並ぶ")
func radiiAreThreeDescendingSteps() {
    #expect(AppRadius.large == 28)
    #expect(AppRadius.medium == 18)
    #expect(AppRadius.small == 12)
    #expect(AppRadius.large > AppRadius.medium && AppRadius.medium > AppRadius.small)
}
```

- [ ] **Step 2: 失敗を確かめる**（Task 1 Step 2 のコマンドで `-only-testing:HiraganaMatchingGameTests/AppShapeTests`。Expected: ビルドエラー）
- [ ] **Step 3: 実装する**（Interfaces のとおり）
- [ ] **Step 4: 通ることを確かめる**（Expected: `passedTests` 1・`failedTests` 0）
- [ ] **Step 5: Commit**

```bash
git add app/HiraganaMatchingGame/DesignSystem/AppShape.swift app/HiraganaMatchingGame/DesignSystem/AppTypography.swift app/HiraganaMatchingGameTests/AppShapeTests.swift
git commit -m "feat: 角丸・影・文字の共通定義を足す（#74）"
```

---

### Task 3: 明るい表示に固定する

**Files:**
- Create: `app/HiraganaMatchingGame/DesignSystem/AppAppearance.swift`
- Modify: `app/HiraganaMatchingGame/ContentView.swift`（`body` のいちばん外側の `ZStack`。今は `NavigationStack` に `.appTextSizeLimit()` が付いている 118 行目付近）
- Modify: `app/HiraganaMatchingGame/Views/Tutorial/TutorialView.swift`（84 行目の `.appTextSizeLimit()` の隣）

**Interfaces:**
- Produces: `extension View { func appLightAppearance() -> some View }`（中身は `preferredColorScheme(.light)`。コメントに「シートは環境を引き継がないことがあるので、シートの中身にも付ける（#74）」）

- [ ] **Step 1:** `AppAppearance.swift` に `appLightAppearance()` を書く。
- [ ] **Step 2:** `ContentView` の `body` の外側の `ZStack` に `.appLightAppearance()` を付ける（`LaunchView` も `NavigationStack` の外の `ZStack` の中にあるため。Review Focus 2）。
- [ ] **Step 3:** `TutorialView` の `.appTextSizeLimit()` の次の行に `.appLightAppearance()` を付ける（`ContentView` と `SettingsView` の 2 つのシートの入口を、これ 1 か所で覆う）。
- [ ] **Step 4: ビルド**

Run（`app/` から）: `xcodebuild build -project HiraganaMatchingGame.xcodeproj -scheme HiraganaMatchingGame -destination 'generic/platform=iOS Simulator' > /tmp/pr1-t3-build.log 2>&1; echo $?`
Expected: `0`

- [ ] **Step 5: ダークモードの端末で撮って確かめる**（`ios-simulator-app-verification` スキルの手順。タップは一時的な XCUITest で行い、コミットしない）
  1. `xcrun simctl boot <UDID>; xcrun simctl bootstatus <UDID> -b; xcrun simctl ui <UDID> appearance dark`
  2. アプリを入れ直して初回起動 → スプラッシュ（`LaunchView`）・チュートリアル（`ContentView` のシート）を撮る。
  3. チュートリアルを閉じる → ホームを撮る → `xcrun simctl ui <UDID> appearance light` → `dark` に戻す → もう一度ホームを撮る（Review Focus 5）。
  4. 保護者ゲートに答えて設定画面 → 「チュートリアル」からシートを開いて撮る → 閉じて、もう一度開いて撮る（Review Focus 1。2 周目まで）。

  Expected: どの画像も明るい表示（背景が黒に近くない。スプラッシュはピンク〜オレンジ）。比べるため、同じ画面を `appearance light` でも 1 枚ずつ撮り、見た目が同じことを確かめる。

- [ ] **Step 6: 文字サイズの上限が効いたままか確かめる**（Review Focus 3）

一時的な XCUITest で `app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]` を渡してホームとチュートリアルを撮り、`UICTContentSizeCategoryXXXL` で撮った画像と文字の大きさが同じことを確かめる。

- [ ] **Step 7: Commit**

```bash
git add app/HiraganaMatchingGame/DesignSystem/AppAppearance.swift app/HiraganaMatchingGame/ContentView.swift app/HiraganaMatchingGame/Views/Tutorial/TutorialView.swift
git commit -m "feat: アプリを明るい表示に固定する（#74）"
```

---

### Task 4: デザインの決まりを書き直し、CLAUDE.md に入口を書く

**Files:**
- Modify: `docs/design/design-system.md`（全面書き直し。v1.0・2026-12-05）
- Delete: `docs/design/design-system-implementation-memo.md`（2025-09 の「非破壊の導入計画」。今回の設計書と計画で置き換わる。`git rm` で消し、履歴には残る）
- Modify: `CLAUDE.md`（「実装の注意」に 2 行）

- [ ] **Step 1:** `design-system.md` を次の見出しで書き直す。値は Task 1・2 の Interfaces と同じにする（食い違いを作らない）。
  1. 世界観（B ポップ・もっちー・明るい表示に固定・グラデーションなし）と設計書へのリンク
  2. 色の表（名前・値・使う所・白／ink のどちらの文字を載せるか）。「`sky` の上に白い文字を置かない（2.56:1）。白い文字のボタンは `skyDeep`」を太字で書く
  3. 角丸・影・文字（`AppRadius`・`appCardShadow()`・`AppFont.rounded`）
  4. 使い方（新しい画面は `AppPalette` などを使い、`Color(red:` や `Color.pink` を直接書かない。物差し④: 今 122 行 → PR6 の後に 0）
- [ ] **Step 2:** `CLAUDE.md` の「実装の注意」に足す:
  - `色・角丸・影・文字は app/HiraganaMatchingGame/DesignSystem/ の共通定義を使う（#74）。決まりは docs/design/design-system.md。色を足したら AppPaletteTests にコントラスト比の組み合わせを足す。`
  - `アプリは明るい表示に固定している（appLightAppearance()。ContentView の外側の ZStack と TutorialView に付けている）。シートを足したら、シートの中身にも付ける（#74）。`
- [ ] **Step 3:** `grep -n "#74" CLAUDE.md` で、古い状態を書いた行が残っていないか確かめる。
- [ ] **Step 4: Commit**

```bash
git add docs/design/design-system.md CLAUDE.md
git rm docs/design/design-system-implementation-memo.md
git commit -m "docs: 新しいデザインの決まりを書き、CLAUDE.md に入口を書く（#74）"
```

---

### Task 5: lint・全テスト・PR

- [ ] **Step 1: lint**（リポジトリのルートから）

Run: `brew upgrade swiftformat swiftlint; swiftformat . ; swiftlint --fix; swiftformat . ; swiftlint lint --strict > /tmp/pr1-lint.log 2>&1; echo $?; git status --short`
Expected: `0`。整形で変わったファイルがあれば、意図した差分か `git diff` で見てからコミットする。

- [ ] **Step 2: 空行のインデント**

Run: `git diff origin/main -- '*.swift' | cat -e | grep -n '^+\$$' | head`
Expected: 新しく書いたファイル以外で、触っていない空行の削除がない（`python3 scripts/check-blank-line-indent.py` で 0 件）

- [ ] **Step 3: ユニットテスト全件**

Run（`app/` から）: `xcodebuild test -project HiraganaMatchingGame.xcodeproj -scheme HiraganaMatchingGame -destination 'platform=iOS Simulator,id=<UDID>' -only-testing:HiraganaMatchingGameTests -resultBundlePath /tmp/pr1-all.xcresult > /tmp/pr1-all.log 2>&1; echo $?` → `xcrun xcresulttool get test-results summary --path /tmp/pr1-all.xcresult`
Expected: `failedTests` 0。実行件数が main の件数＋5（Task 1 の 4・Task 2 の 1）

- [ ] **Step 4: PR を出す前に PO に確認**（push と PR 作成は AskUserQuestion で許可を取る）。本文は「やったこと／確かめたこと（Task 3 の撮影結果・テスト件数）／確かめていないこと（実機）」、最後に `Refs #74`。
- [ ] **Step 5:** CI の `lint`・`test` が一覧に出て pass になったことを `gh pr checks <N>` で読み、`test` のログの `Test run with N tests` で件数を確かめてからマージを聞く。
