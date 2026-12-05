# #74 PR2 アイコンともっちー Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** アプリのアイコン 3 種（明るい・ダーク・ティンテッド）を B ポップに替え、もっちーの 4 表情の画像を入れ、起動画面（`LaunchView`）と「アプリについて」のアイコン表示（`AppIconView`）を新しい絵にする。

**Architecture:** 絵は Gemini で作った JPEG を元にし、キャラは macOS の Vision（`VNGenerateForegroundInstanceMaskRequest`）で背景を抜く。抜いた絵は「透明でない範囲で切り、正方形の枠に足元をそろえて置く」形に正規化して asset catalog に入れるので、表情を切り替えても大きさと立ち位置が跳ねない。切り抜きのスクリプトはリポに置き、同じ手順で作り直せるようにする。画面からは `MocchiExpression`（4 表情）と `MocchiArt`（カードを持つ姿・アイコンの絵）の名前だけで絵を呼ぶ。PR は main ではなく、まとめ用ブランチ `redesign/74` に向けて出す。

**Tech Stack:** SwiftUI / Swift Testing / XCUITest（一時的）/ asset catalog / Vision・Core Image（macOS の swift スクリプト）/ sips / xcrun assetutil / Gemini（Chrome の claude-in-chrome）

**Spec:** `docs/superpowers/specs/2026-12-05-74-kid-friendly-redesign-design.md`（5 章 PR2 の行、4.3 キャラ、7 章）

## Global Constraints

- 1.0.5 はデザインの見直し（`redesign/74`）とまとめて出す（PO 判断 2026-12-05 夜。比べた案: 今の main で先に出す）。main で先にリリースしないので、`MARKETING_VERSION` は 1.0.5 のまま触らない。
- PR は `redesign/74` に向けて出す（設計書 7 章）。PR 本文は `Refs #74`（`Closes` / `Fixes` は書かない）。main には出さない。
- 色はグラデーションを使わない。色は `AppPalette` の名前で使う（`Color(red:` を新しく書かない。物差し④）。
- `sky` の上に白い文字を置かない（2.56:1）。`sky` の上の文字は `ink`（`AppPaletteTests` で 4.5 以上を確認済み）。
- 文字は `AppFont.rounded(_:)`。明るい表示に固定済みなので、触った画面の `colorScheme == .dark` の分岐は消す（設計書 4.4）。
- 「視差効果を減らす」がオンのときは動かさない（設計書 7 章「作る人が決めてよいこと」）。
- 明るいアイコンの PNG は透明なし・1024×1024（`sips -g hasAlpha` が `no`）。
- キャラの画像の px は「いちばん大きく出す pt × 3」以上。いちばん大きいのは起動画面の 280pt なので 900px にそろえる。
- 新しいファイルは `app/HiraganaMatchingGame/` 以下に置けばフォルダ同期でターゲットに入る（pbxproj を手で触らない）。
- Swift の空行のインデントを消さない（`scripts/git-hooks/pre-commit`）。SwiftLint はルートから。baseline には `LaunchView.swift` の `line_length` 3 件と `no_print_statements` 1 件（`#Preview` の `print`）が凍結されている（`AppIconView.swift` は 0 件）。書き直しで消えるのはよく、消えたら `swiftlint lint --quiet --write-baseline .swiftlint-baseline.json` で再生成してコミットする。新しい違反は作らない。
- 採用しなかった絵の原画はリポに入れない（`~/Downloads/hiragana-mocchi-<日付>/` へ移す）。プロンプトは #74 にコメントで残す。

## この計画でやらないこと

- チュートリアル・ホーム・ゲーム画面でもっちーを使うこと（PR3〜PR5）。この PR では画像と `MocchiView` を用意し、使うのは `LaunchView` だけ。
- ストアの数字（物差し⑥）の記録。`redesign/74` を main にマージしてリリースする前に行う。
- ストアのスクリーンショット。

## Review Focus

1. **アイコンを 29px に縮めたとき、「あ」ともっちーの両方が分かる**（物差し③）→ Task 1 の Step 5 で 3 種とも 29px に縮めて読む。
2. **切り抜いた PNG のふちに背景の青が残る**（PR3 で白い吹き出しに載せると青い輪が見える）→ Task 2 の Step 5 で白とマゼンタの上に重ねて目で見る。`MocchiAssetTests` で四隅が透明なことを固定する。
3. **4 表情で顔・色・大きさが違って見え、「同じ子」に見えない**（設計書 2 章の失敗の形）→ 大きさと立ち位置は Task 2 のスクリプトの正規化と `MocchiAssetTests` の「足元の行」のテストで固定し、顔と色は Task 2 の Step 7 で PO に見てもらう。
4. **横向きの iPhone SE で起動画面を開く** → もっちーと文字が画面に収まり、3 秒後に起動画面が消えて次の画面に進む → Task 4 の Step 6 の一時的な XCUITest（起動画面があることを先に assert してから frame を見る。消えるところまで待つ）。
5. **「視差効果を減らす」がオンで起動する** → もっちーは拡大せず等倍で、文字は最初から見えている → Task 4 の `LaunchAnimationTests`（拡大の初期値と文字の初期の不透明度・フェードの長さを固定）。撮影では見分けられない（1.5 秒後には、アニメーションがあってもなくても同じ絵になる）ので、撮影は崩れていないかの確認だけにする。

## 人の判断点

- **J1（Task 2 の後）**: 4 表情が「同じ子」に見えるか。PO が確認ページで選ぶ（作り直す表情を選べる形）。
- **J2（Task 5）**: push・PR の作成・マージは AskUserQuestion で聞く。

---

### Task 0: まとめ用ブランチと作業ブランチを作る

**Files:** この計画書のコミットだけ

- [ ] **Step 1:** `git fetch origin && git switch -c redesign/74 origin/main`
- [ ] **Step 2:** `redesign/74` の push を AskUserQuestion で聞いてから `git push -u origin redesign/74`。Ruleset は main だけなので、このブランチは保護されない（`gh api repos/es0612/HiraganaMatchingGame/rulesets` で `main protection (#32)` の 1 件だけと 2026-12-05 に確認）。
- [ ] **Step 3:** `git switch -c feat/74-pr2-icon-mocchi redesign/74`
- [ ] **Step 4:** `git config core.hooksPath` が `scripts/git-hooks` を返すことを確かめる（返らなければ設定する）。
- [ ] **Step 5:** この計画書（main の作業ツリーに未コミットで置いてある）を作業ブランチでコミットする: `git add docs/superpowers/plans/2026-12-05-74-pr2-icon-mocchi.md && git commit -m "docs: #74 PR2 の計画を書く"`

---

### Task 1: 切り抜きのスクリプトとアプリのアイコン 3 種

**Files:**
- Create: `scripts/design/cutout-foreground.swift`
- Modify: `app/HiraganaMatchingGame/Assets.xcassets/AppIcon.appiconset/Contents.json`
- Delete: `app/HiraganaMatchingGame/Assets.xcassets/AppIcon.appiconset/AppIcon.png`・`AppIcon 1.png`・`AppIcon 2.png`
- Create: 同じフォルダに `AppIcon-light.png`・`AppIcon-dark.png`・`AppIcon-tinted.png`

**Interfaces:**
- Produces: `swift scripts/design/cutout-foreground.swift <入力> <出力> [--trim] [--size N] [--background RRGGBB]`
  - 切り抜きは 2026-12-05 に scratchpad で試した形: `VNImageRequestHandler(url:)` → `VNGenerateForegroundInstanceMaskRequest` → `generateMaskedImage(ofInstances: obs.allInstances, from:, croppedToInstancesExtent: false)` → `CIContext.writePNGRepresentation(format: .RGBA8, colorSpace: sRGB)`。アイコンの原画では前景 1 件、カードごときれいに抜けた。透明でない範囲（alpha > 8）は x 199〜824・y 181〜822（枠の 61%×62%）だった。
  - `--trim`: 透明でない範囲で切り、その長いほうの辺 ÷ 0.92 を 1 辺とする正方形の枠に置く。横は中央、縦は足元（範囲の下端）を枠の下から 4% の位置にそろえる。
  - `--size N`: 最後に N×N に縮める（`CILanczosScaleTransform`）。
  - `--background RRGGBB`: 抜いた絵をその色の上に重ね、透明なしで書き出す（`--trim` と一緒には使わない）。
  - 前景が 0 件なら終了コード 1。

- [ ] **Step 1: スクリプトを書き、アイコンの原画で試す**
  `swift scripts/design/cutout-foreground.swift docs/design/redesign-2026-12/icon-b-flat-mochi.jpeg /private/tmp/<scratchpad>/trim.png --trim --size 900` の出力を Read し、もっちーとカードが枠いっぱい（上下左右に約 4% の余白）で、足元が下にそろっていることを見る。前景 0 件の画像（無地の 1024 の PNG を `sips` で作る）で終了コード 1 になることも見る。
- [ ] **Step 2: 明るいアイコン**

```bash
cd app/HiraganaMatchingGame/Assets.xcassets/AppIcon.appiconset
sips -s format png ../../../../docs/design/redesign-2026-12/icon-b-flat-mochi.jpeg --out AppIcon-light.png
sips -g hasAlpha -g pixelWidth -g pixelHeight AppIcon-light.png
```
Expected: `hasAlpha: no`・`1024`・`1024`

- [ ] **Step 3: ダークのアイコン** 明るい原画から抜いた絵を `ink`（#1E2A5A）の上に重ねる: `swift scripts/design/cutout-foreground.swift docs/design/redesign-2026-12/icon-b-flat-mochi.jpeg AppIcon-dark.png --background 1E2A5A`。構図が明るい版と必ず同じになるので、Gemini では作り直さない（Claude の判断。背景を黒でなく `ink` にするのは、B ポップの青に近く、明るいアイコンと同じ子に見えやすいため）。`sips -g hasAlpha` が `no` であることを見る。
- [ ] **Step 4: ティンテッドのアイコン**（`generating-app-icon-candidates` スキル）

```bash
sips --matchTo "/System/Library/ColorSync/Profiles/Generic Gray Gamma 2.2 Profile.icc" AppIcon-dark.png --out AppIcon-tinted.png
sips -g space AppIcon-tinted.png   # Expected: space: Gray
```

- [ ] **Step 5: 29px で読む** 3 枚を `sips -s format png -Z 29` → `sips -Z 116` で拡大して Read し、「あ」ともっちーの両方が分かるかを書き留める（PR 本文に使う）。
- [ ] **Step 6:** 古い 3 枚を `git rm` し、`Contents.json` を 3 つの 1024 `universal` の項目にする。`filename` は `AppIcon-light.png`（appearances なし）・`AppIcon-dark.png`（`luminosity` / `dark`）・`AppIcon-tinted.png`（`luminosity` / `tinted`）。
- [ ] **Step 7: 確認** `app/` から `xcodebuild -scheme HiraganaMatchingGame -destination 'generic/platform=iOS Simulator' -derivedDataPath /private/tmp/<scratchpad>/dd build` の後、`xcrun assetutil --info <dd>/Build/Products/Debug-iphonesimulator/HiraganaMatchingGame.app/Assets.car | grep -E 'AppIcon|Appearance'`
  Expected: ダークが `UIAppearanceDark`、ティンテッドが `ISAppearanceTintable` で出る。シミュレータのホーム画面はダーク・ティンテッドに切り替わらない（アイコンの見た目の設定は別）ので、画面での確認はしない（PR に書く）。
- [ ] **Step 8: Commit**

```bash
git add scripts/design/cutout-foreground.swift app/HiraganaMatchingGame/Assets.xcassets/AppIcon.appiconset
git commit -m "feat: アプリのアイコンを B ポップの 3 種（明るい・ダーク・ティンテッド）に替える（#74）"
```

---

### Task 2: もっちーの 4 表情・カードを持つ姿・アイコンの絵

**Files:**
- Create: `docs/design/redesign-2026-12/mocchi-{normal,happy,cheer,think}.jpeg`（原画）
- Create: `app/HiraganaMatchingGame/Assets.xcassets/Mocchi/` に imageset 6 つ。各 `Contents.json` は `universal` 1 枚（`scale` なし）。`Mocchi/` フォルダ自体の `Contents.json` は `info` だけにし、`provides-namespace` は付けない（付けると名前が `Mocchi/MocchiHappy` になる）
  - `MocchiNormal`・`MocchiHappy`・`MocchiCheer`・`MocchiThink`・`MocchiHoldingCard`: `--trim --size 900`、透明あり
  - `AppIconArtwork`: `AppIcon-light.png` を `sips -Z 300` で縮めたもの（「アプリについて」の 100pt × 3）
- Create: `app/HiraganaMatchingGame/Views/Components/MocchiView.swift`
- Test: `app/HiraganaMatchingGameTests/MocchiAssetTests.swift`

**Interfaces:**
- Produces:
  - `enum MocchiExpression: String, CaseIterable { case normal, happy, cheer, think }` と `var assetName: String`（`"Mocchi"` + rawValue の先頭を大文字。例 `.happy` → `"MocchiHappy"`）
  - 表情の使い分け（設計書 4.3）: `normal` ふつう／`happy` にっこり（正解）／`cheer` おうえん（まちがい・はげまし）／`think` かんがえる（ヒント）
  - `enum MocchiArt { static let holdingCard = "MocchiHoldingCard"; static let appIcon = "AppIconArtwork" }`
  - `struct MocchiView: View { init(expression: MocchiExpression, size: CGFloat) }` — `resizable().scaledToFit()` で `size`×`size` に収める。飾りなので `accessibilityHidden(true)`（読み上げ文は PR3 で `AccessibilityText` に足す）

- [ ] **Step 1: 失敗するテストを書く**（キャラの画像 5 つを `arguments` にする）

```swift
static let characterAssets = MocchiExpression.allCases.map(\.assetName) + [MocchiArt.holdingCard]

@Test("キャラの画像がアプリに入っていて、900px 以上ある", arguments: characterAssets)
func assetExists(name: String) throws {
    let image = try #require(UIImage(named: name))
    #expect(image.size.width * image.scale >= 900)
}

@Test("四隅が透明（背景の青が残っていない）", arguments: characterAssets)
func cornersAreTransparent(name: String) throws
// cgImage を RGBA8 の CGContext に描き、四隅の alpha が 0

@Test("足元の行がそろっている（表情を切り替えても立ち位置が跳ねない）", arguments: characterAssets)
func feetAreAligned(name: String) throws
// 下から数えて最初に alpha > 8 の画素がある行が、高さの 4% ± 1% にある

@Test("表情の名前と画像の名前の対応")
func assetNames() {
    #expect(MocchiExpression.happy.assetName == "MocchiHappy")
    #expect(MocchiExpression.allCases.count == 4)
    #expect(UIImage(named: MocchiArt.appIcon) != nil)
}
```

- [ ] **Step 2:** テストを走らせ、`MocchiExpression` がなくてビルドが失敗することを確かめる（`-only-testing:HiraganaMatchingGameTests/MocchiAssetTests`。0 件で通ったら失敗扱いにして指定を直す）。
- [ ] **Step 3:** `MocchiHoldingCard` を `--trim --size 900` で、`AppIconArtwork` を `sips -Z 300` で作り、imageset に置く。
- [ ] **Step 4: 表情を Gemini で作る** Chrome で `https://gemini.google.com/app` を開き、左の履歴から B ポップを作ったチャット（プロンプトに `like a modern sticker` を含む。#74 の 2026-12-05 のコメント）を開く。見つからないときは新しいチャットで `icon-b-flat-mochi.jpeg` を添付して頼み、どちらで作ったかを #74 に書く。1 表情ずつ頼む（同じチャットのほうが顔がそろう。設計書 4.3）。共通部分:
  `Now draw the same character alone, WITHOUT the card, full body, centered, facing the viewer, same flat sticker style and same colors. Expression: <表情>. Solid flat background #3FA9F5 filling the whole square edge to edge. Nothing else in the image, no text, no frame, no shadow on the ground.`
  `<表情>`: normal = `calm gentle smile, eyes open`／happy = `big happy smile with closed happy eyes, both arms raised in joy`／cheer = `encouraging face, one fist raised as if saying "you can do it"`／think = `thinking, one hand on the cheek, eyes looking up`。
  ダウンロード前に `ls -t ~/Downloads | head -3` を控え、新しい `Gemini_Generated_Image_*.jpeg` を `docs/design/redesign-2026-12/mocchi-<表情>.jpeg` に `mv` する。既存のキャラクターに似ていないかを目で見て、気づいたことを #74 のコメントに書く（設計書 8 章）。
- [ ] **Step 5: 抜いて並べて見る** 4 枚を `--trim --size 900` で imageset に置く。白（#FFFFFF）とマゼンタの上に重ねた 400px 版を作って Read し、ふちに青が残っていないか、手や足が欠けていないかを見る。欠けていたら、その表情だけ Step 4 をやり直す。
- [ ] **Step 6:** `MocchiView.swift` を書き、テストを走らせて通ることを確かめる（件数が 0 でないことも見る）。
- [ ] **Step 7: J1（PO の判断）** `visual-confirm` スキルで確認ページを出す。材料は、アイコン（180px）と 4 表情（各 180px と 60px）を 1 枚に並べた画像。質問は「4 表情は同じ子に見えますか？」（選択肢: このまま進める（推奨）／作り直す表情を選ぶ／全部作り直す）。factory#19（2026-12-05 マージ）は手元のスキル（`~/.claude/skills/visual-confirm` → `factory-main`。detached HEAD で未反映）にまだ入っていないので、publish の結果が `not_armed` なら、同じ質問を AskUserQuestion で 1 回だけ聞く（#19 の動きを手で行う）。作り直しになったら Step 4 に戻る。
- [ ] **Step 8: Commit**

```bash
git add docs/design/redesign-2026-12/mocchi-*.jpeg app/HiraganaMatchingGame/Assets.xcassets/Mocchi app/HiraganaMatchingGame/Views/Components/MocchiView.swift app/HiraganaMatchingGameTests/MocchiAssetTests.swift
git commit -m "feat: もっちーの 4 表情とカードを持つ姿の画像を入れる（#74）"
```

---

### Task 3: 「アプリについて」のアイコン表示

**Files:**
- Modify: `app/HiraganaMatchingGame/Views/AppIconView.swift`（全体を書き直す。`AppIconDarkView`・`AppIconTintedView` とそのプレビューは消す。呼び出しは 2026-12-05 に grep して `SettingsView.swift:321` の `AppIconView(size: 100)` だけ）
- Test: `app/HiraganaMatchingGameTests/AppIconViewTests.swift`

**Interfaces:**
- Consumes: `MocchiArt.appIcon`（Task 2）
- Produces: `struct AppIconView: View { init(size: CGFloat = 1024) }`（呼び出し側は変えない）

- [ ] **Step 1: 失敗するテストを書く** `ImageRenderer(content: AppIconView(size: 100))`（`scale = 1`）の画像の画素を読む。

```swift
@Test("背景は sky で、角は iOS のアイコンの角丸で透明")
@MainActor func rendersSkyBackgroundWithRoundedCorners() throws
// (2, 2) の alpha が 0、(50, 3) の色が AppPalette.sky と各チャンネル ±8 以内（JPEG 由来の揺れを見込む）
```

- [ ] **Step 2:** テストが失敗することを確かめる（今はピンクのグラデーション）。
- [ ] **Step 3:** `AppIconView` を `Image(MocchiArt.appIcon).resizable().scaledToFit()` を `size`×`size` にし、`RoundedRectangle(cornerRadius: size * 0.2237)` で切る形にする。飾りなので `accessibilityHidden(true)`。
- [ ] **Step 4:** テストが通ることを確かめる。
- [ ] **Step 5: Commit**

```bash
git add app/HiraganaMatchingGame/Views/AppIconView.swift app/HiraganaMatchingGameTests/AppIconViewTests.swift
git commit -m "feat: 「アプリについて」のアイコン表示を新しいアイコンの絵にする（#74）"
```

---

### Task 4: 起動画面

**Files:**
- Modify: `app/HiraganaMatchingGame/Views/LaunchView.swift`（全体を書き直す。呼び出しは `ContentView.swift:134` だけで、`onComplete` の形は変えない）
- Modify: `app/HiraganaMatchingGame/Utils/AccessibilityText.swift`（`static let launchMocchi = "もっちー"` を足す）
- Test: `app/HiraganaMatchingGameTests/LaunchAnimationTests.swift`、`AccessibilityTextTests.swift`

**Interfaces:**
- Consumes: `MocchiArt.holdingCard`、`AppPalette.sky` / `.ink`、`AppFont.rounded(_:)`
- Produces（`LaunchView.swift` の中）:
  - `enum LaunchAnimation { static func initialScale(reduceMotion: Bool) -> CGFloat; static func initialTextOpacity(reduceMotion: Bool) -> Double; static func textFadeDuration(reduceMotion: Bool) -> Double }`
  - 識別子: もっちーの画像 `launch.mocchi`、「ひらがな」の文字 `launch.title`、いちばん下の文 `launch.tagline`

- [ ] **Step 1: 失敗するテストを書く**

```swift
@Test("視差効果を減らすがオンなら、もっちーは等倍で、文字は最初から見えている")
func reduceMotionShowsEverythingAtOnce() {
    #expect(LaunchAnimation.initialScale(reduceMotion: true) == 1.0)
    #expect(LaunchAnimation.initialTextOpacity(reduceMotion: true) == 1.0)
    #expect(LaunchAnimation.textFadeDuration(reduceMotion: true) == 0)
}

@Test("ふだんは、もっちーが 0.5 倍から大きくなり、文字は 0.6 秒でフェードインする")
func defaultAnimates() {
    #expect(LaunchAnimation.initialScale(reduceMotion: false) == 0.5)
    #expect(LaunchAnimation.initialTextOpacity(reduceMotion: false) == 0)
    #expect(LaunchAnimation.textFadeDuration(reduceMotion: false) == 0.6)
}
```
`AccessibilityTextTests` に `#expect(AccessibilityText.launchMocchi == "もっちー")` を足す。

- [ ] **Step 2:** 失敗を確かめる。
- [ ] **Step 3: 書き直す** 背景は `AppPalette.sky.color` 一色（`ignoresSafeArea()`）。`Image(MocchiArt.holdingCard)`（幅 `min(画面の短い辺 * 0.6, 280)`、`accessibilityLabel(AccessibilityText.launchMocchi)`、識別子 `launch.mocchi`）。その下に「ひらがな」（`AppFont.rounded(.largeTitle)`・識別子 `launch.title`）・「マッチングゲーム」（`.title2`）・「楽しくひらがなを覚えよう！」（`.headline`・識別子 `launch.tagline`）を、すべて `AppPalette.ink.color` で。🎮🌟🎯 の行と `@Environment(\.colorScheme)` とその分岐は消す（Claude の判断: 絵文字はもっちーと役割が重なる。取り消せる）。`@Environment(\.accessibilityReduceMotion)` を読み、`scale`・文字の `opacity` の初期値とフェードの長さは `LaunchAnimation` の 3 つの関数から取る（オンのときは spring も付けない）。横向きで縦が足りないときに備え、中身を `ViewThatFits(in: .vertical)` で「縦積み」→「横並び（絵の右に文字）」の順に試す（#113 の保護者ゲートと同じ考え方）。`DispatchQueue.main.asyncAfter(deadline: .now() + AppConstants.Timing.launchDuration)` で `onComplete()` を呼ぶ動きはそのまま残す。
- [ ] **Step 4:** テストが通ることを確かめる。
- [ ] **Step 5:** 全部のユニットテストを UDID 指定で走らせ、`xcresulttool get test-results summary` で失敗 0・件数が 264 件（PR1 の後）＋この PR で足した件数であることを読む。
- [ ] **Step 6: 横向きの収まりと、消えるところまでを確かめる**（一時的な XCUITest。iPhone SE 第 3 世代）
  - `XCUIDevice.shared.orientation = .landscapeLeft` にしてから `app.launch()`。
  - `XCTAssertTrue(app.images["launch.mocchi"].waitForExistence(timeout: 1))` で起動画面があることを先に確かめ、その後で `launch.mocchi`・`launch.title`・`launch.tagline` の `frame` が `app.windows.firstMatch.frame` の中にあることを assert する（3 秒で消えるので、存在を確かめずに frame を読むと何も確かめないことがある）。
  - `XCTAssertTrue(app.images["launch.mocchi"].waitForNonExistence(timeout: 5))` で、起動画面が消えるところまで待つ。消えた後にチュートリアルかホームの要素が出ていることを assert する。
  - 縦向きでも同じテストを 1 回走らせる。終わったら一時的なテストは消す。
- [ ] **Step 7: 撮る**（`xcrun simctl io <UDID> screenshot`。`simctl launch` から 1.5 秒後。崩れていないかの確認で、アニメーションの有無はここでは見分けない）: SE 第 3 世代の縦・横、3 倍の端末（`xcrun simctl list devices available` で iPhone 17 などを選ぶ。900px の絵が引き伸ばされていないか）の縦、XXXL、端末をダーク（`xcrun simctl ui <UDID> appearance dark`）、視差効果を減らす（`xcrun simctl spawn <UDID> defaults write com.apple.Accessibility ReduceMotionEnabled -bool true`。CLAUDE.md の例外）。横向きは `simctl io` の画像を使う（`app.screenshot()` は横向きで崩れる。CLAUDE.md）。撮り終えたら、ダーク・視差効果の設定を元に戻す。
- [ ] **Step 8: Commit**

```bash
git add app/HiraganaMatchingGame/Views/LaunchView.swift app/HiraganaMatchingGame/Utils/AccessibilityText.swift app/HiraganaMatchingGameTests/LaunchAnimationTests.swift app/HiraganaMatchingGameTests/AccessibilityTextTests.swift
git commit -m "feat: 起動画面を B ポップの青ともっちーにする（#74）"
```

---

### Task 5: 決まりの文書と PR

**Files:**
- Modify: `docs/design/design-system.md`（「5. もっちー」の節: 4 表情の名前と使う場面、`MocchiView` の使い方、作り直し方〔Gemini の同じチャット → `scripts/design/cutout-foreground.swift --trim --size 900`〕、四隅の透明と足元の行を `MocchiAssetTests` が見ていること）
- Modify: `docs/superpowers/specs/2026-12-05-74-kid-friendly-redesign-design.md`（4.3 の「切り抜く方法は PR2 で決める（未確認）」を「Vision の前景切り抜きで決定。2026-12-05 に試して前景 1 件で抜けた」に。ダークのアイコンは抜いた絵を #1E2A5A に重ねたことを足す。7 章の表に「1.0.5 の出し方: デザインの見直しとまとめて出す（PO 判断 2026-12-05 夜）」の行を足す）
- Modify: `CLAUDE.md`（「実装の注意」の色の行の次に 1 行: もっちーの画像は `MocchiExpression` / `MocchiArt` の名前で使い、作り直しは `design-system.md` の 5 章）
- Modify（消えていたら）: `.swiftlint-baseline.json`

- [ ] **Step 1:** 上の文書を書く。`grep -n "#74" CLAUDE.md` で、#74 の状態を書いている行が古くなっていないかを見る。
- [ ] **Step 2:** ルートから `brew upgrade swiftformat swiftlint` → `swiftformat .` → `swiftlint --strict`。差分ゼロ・新しい違反 0 を確かめる。`LaunchView.swift` の凍結分が消えていたら baseline を再生成する。
- [ ] **Step 3:** `git diff redesign/74 | cat -e` で、触っていない空行のインデントが消えていないかを見る。
- [ ] **Step 4: Commit**

```bash
git add docs/design/design-system.md docs/superpowers/specs/2026-12-05-74-kid-friendly-redesign-design.md CLAUDE.md .swiftlint-baseline.json
git commit -m "docs: もっちーの画像の使い方と作り直し方を書く（#74）"
```

- [ ] **Step 5: J2** push・PR の作成（base は `redesign/74`）・マージを AskUserQuestion で聞く。PR 本文には、29px の結果（Review Focus 1）、撮った画面の一覧、ダーク・ティンテッドは `assetutil` だけで確かめたこと、`Refs #74` を書く。push の前に `git show --stat HEAD` とブランチ全体の `git diff --stat redesign/74` で含まれるファイルを見る。
- [ ] **Step 6:** CI は `pull_request` に base の絞り込みがないので、`redesign/74` 向けの PR でも `lint`・`test` が走る（2026-12-05 に `.github/workflows/*.yml` の `on:` を読んで確認）。マージの前に、`test` が一覧に出て pass になっていること、ログの `Test run with N tests` の N、このブランチのすべてのコミットの run を `gh run list --branch feat/74-pr2-icon-mocchi --workflow test.yml` で読む。
