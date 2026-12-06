# #74 PR6（残りの画面の色をそろえる）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** コレクション・実績・設定（ライセンス・アプリについて を含む）・保護者ゲートの色を `DesignSystem` の共通定義にそろえ、`Views/` に直接書いた色を 0 行にする。

**Architecture:** 画面の作り（並び・文言・ボタン）は変えず、色・角丸・影だけを置き換える。置き換え先は下の「対応表」1 つで決める。直接書いた色が戻ってこないよう、行を数えるスクリプトを足し、CI の `lint` ジョブで走らせる（PO 判断 2026-12-06）。

**Tech Stack:** SwiftUI、Swift Testing、Python 3（`scripts/`、`unittest`）、GitHub Actions

**Spec:** `docs/superpowers/specs/2026-12-05-74-kid-friendly-redesign-design.md`（5 章 PR6 行、6 章の物差し④）／`docs/design/design-system.md`

**出し先:** `redesign/74`（PR2〜5 と同じリリースで、全画面の色がそろう。設計書 101 行目で Claude に任された判断）

## Global Constraints

- 画面はいつも明るい表示。`colorScheme` の分岐とグラデーションは使わない（design-system.md 1 章・4 章）。
- 文字と背景は 4.5:1 以上。新しい色の組は `AppPaletteTests` に足す（design-system.md 2 章）。
- 影は `appCardShadow()` を**背景の形だけ**に付ける（中の文字に影を乗せない。PR5）。
- `accessibilityIdentifier` を入れ物に付けない（中の部品の識別子を上書きする。PR5）。
- ボタンとラベルの文言は変えない（UI テストが「コレクション」「実績」「設定」「戻る」「消す」「OK」などを探す）。書体（`AppFont`）は範囲外。
- 物差し④（公式）は設計書の式（`Color(red:` と `Color.<色名>`）で数え、`Views/` 全体 18 行 → 0 行。広い式（Task 1 のスクリプト）の数は別の数字として並べて書く。

### 対応表（置き換え先はこれだけで決める）

| 今 | 置き換え先 |
|---|---|
| 画面の背景（`LinearGradient`・既定の背景） | `AppPalette.skyLight.color.ignoresSafeArea()` |
| 主な文字（`.primary`、`colorScheme` の三項の `.white`/`.black`） | `AppPalette.ink.color` |
| 補助の文字（`.secondary`、`.gray`） | `AppPalette.inkSoft.color`（Task 1 で足す単色。不透明度で薄めない） |
| カードの塗り（`white.opacity(0.8)`、`systemGray6`） | `AppPalette.white.color`。角丸は大きいカード `AppRadius.large`、小さいカード `AppRadius.medium`、バッジ `AppRadius.small` |
| カードの影（`.shadow(color: .black…)`） | 背景の形に `appCardShadow()` |
| ロック中・未達成の塗り（`gray.opacity`、`systemGray5`） | `AppPalette.white.color.opacity(0.6)`、影なし、ふち `ink.opacity(0.1)`。中の文字は `inkSoft` のまま（薄くしない。ロックは鍵の絵と塗りで示す） |
| 進み具合のバー | 下地 `ink.opacity(0.1)`、塗り `sky` |
| 強調の文字（`.orange`・`.yellow` の文字） | `ink`（太字のまま）。`sunny` は塗りだけに使い、文字やアイコンの色にしない |
| 強調の塗り（`orange/yellow.opacity`） | `AppPalette.sunny.color`（上の文字は `ink`） |
| 「達成済み」などの緑 | `AppPalette.success.color` |
| 消す系の行（「設定をリセット」「プレイデータをリセット」） | 白いカード、文字とアイコンは `error`、ふち `error.opacity(0.4)` |
| リンク風の文字（`.blue`） | `AppPalette.skyDeep.color` |
| 移動する行（ライセンス・アプリについて・チュートリアル） | 白いカード、文字 `ink`、アイコン `skyDeep` |
| 実績ごとの 6 色（`Achievement.iconColor`） | **1 色にそろえる（PO 判断 2026-12-06）**。達成は `sunny` の円に `ink` のアイコン、未達成は `ink.opacity(0.08)` の円に `inkSoft` のアイコン。`iconColor` は消す |
| 行ごとの 10 色（`getGroupColor`） | **1 色にそろえる（PO 判断 2026-12-06）**。開いた文字のカードは白に `sky` のふち 2pt。`getGroupColor` は消す |
| トグル・スライダー（OS の部品） | 変えない（範囲外） |

## Review Focus

1. 保護者ゲートの横向き SE と XXXL で、0・消す・OK の段まで押せる（#113 で一度はみ出した）。XXXL の縦は画面の中、横向き SE は #113 で決めたとおりスクロールで届く（キーの大きさ・間隔は変えていない）。→ Task 5 の一時 UI テスト（`frame` で判定）。
2. ゲートの「ちがうよ」と 30 秒ロックの文が読める色で、ロックが明けた後に通れる。ロックはシミュレータに残るので、いちばん最後に撮り、30 秒たってから正しく答えて設定に入るところまで見る。→ Task 5。
3. 設定から入るライセンス・アプリについて・チュートリアルの背景が、設定と同じ `skyLight` になっている。→ Task 5 で撮る。
4. 端末をダークモードにしても 4 画面が明るい。→ Task 5 で `xcrun simctl ui <UDID> appearance dark` にして撮り、終わったら light に戻す。
5. iPad の縦で、コレクションと実績のカードが崩れない。→ Task 5 で 1 枚ずつ撮る。

色の置き換えそのものにはユニットテストの RED がない。確かめるのは、Task 1 のスクリプトの数（RED→GREEN）、`AppPaletteTests` の組、一時 UI テストの `frame`、確認ページの前後比較。

---

### Task 1: 補助の文字色と、直接書いた色を数えるスクリプト

**Files:**
- Modify: `app/HiraganaMatchingGame/DesignSystem/AppPalette.swift`（`inkSoft` を足す）
- Modify: `app/HiraganaMatchingGameTests/AppPaletteTests.swift`
- Create: `scripts/check-direct-colors.py`
- Create: `scripts/tests/test_check_direct_colors.py`
- Modify: `docs/design/design-system.md`（2 章の表に `inkSoft`）

**Interfaces:**
- Produces: `AppPalette.inkSoft`（`PaletteColor(hex: 0x5B6488)`。白に 5.80、`skyLight` に 5.17）
- Produces: `python3 scripts/check-direct-colors.py [path]` — 既定の path は `app/HiraganaMatchingGame/Views`。見つけた行を `file:line: text` で出し、1 行以上なら終了コード 1、0 行なら 0。`--count` で数だけ出す。

- [ ] **Step 1: テストを書く**

`normalTextPairsPass` の組に `(AppPalette.inkSoft, AppPalette.white)`・`(AppPalette.inkSoft, AppPalette.skyLight)`・`(AppPalette.error, AppPalette.white)`・`(AppPalette.skyDeep, AppPalette.white)` を足す。

`scripts/tests/test_check_direct_colors.py`（`unittest`）。次の行はすべて数える:
```
.foregroundColor(colorScheme == .dark ? .white : .primary)
LinearGradient(
.fill(Color.orange.opacity(0.2))
.foregroundColor(isUnlocked ? .white : .gray)
case .firstCompletion: return .blue
.shadow(color: .black.opacity(0.1), radius: 3)
.background(RoundedRectangle(cornerRadius: 12).fill(Color.blue.opacity(0.12)))
.foregroundStyle(.secondary)
Color(.systemGray5)
```
次の行は数えない:
```
.foregroundStyle(AppPalette.white.color)
.fill(AppPalette.ink.color.opacity(0.1))
let isPrimary = true
.font(.title2)
```
もう 1 本: 一時ディレクトリに上の「数える行」だけの `.swift` を置き、終了コード 1 と件数 9 を確かめる。0 行のディレクトリでは終了コード 0。

- [ ] **Step 2: 失敗を見る**

Run: `python3 -I -m unittest discover -s scripts/tests` → `check-direct-colors.py` がないので FAIL。`AppPaletteTests` は `inkSoft` がないのでビルドエラー。

- [ ] **Step 3: 実装する**

式は次の 6 つの OR（`re`、1 行ずつ。`//` で始まるコメント行は数えない）:
`Color\(red:`、`Color\.(色名)\b`、`Color\(\.system`、`colorScheme`、`(Linear|Radial|Angular)Gradient`、`(?<![A-Za-z0-9_])\.(色名|primary|secondary)\b`。
色名は `pink|orange|blue|purple|green|gray|yellow|red|indigo|cyan|mint|teal|brown|black|white`。

- [ ] **Step 4: 通ることを見る**

Run: `python3 -I -m unittest discover -s scripts/tests` → PASS。`AppPaletteTests` → PASS。
Run: `python3 scripts/check-direct-colors.py --count` → 今の数（調べた時点で 4 ファイルに約 95 行）が出て、終了コード 1。この数を ledger に書く（Task 2〜4 で 0 にする出発点）。

- [ ] **Step 5: コミット**（パスを指定して stage）

### Task 2: 保護者ゲートと設定（ライセンス・アプリについて を含む）

**Files:**
- Modify: `app/HiraganaMatchingGame/Views/Settings/ParentalGateView.swift`
- Modify: `app/HiraganaMatchingGame/Views/Settings/SettingsView.swift`（`SettingsView`・`SettingsSection`・`LicenseView`・`AboutView`）

**Interfaces:** Consumes `AppPalette.inkSoft`。

- [ ] **Step 1:** `python3 scripts/check-direct-colors.py app/HiraganaMatchingGame/Views/Settings` → 1 行以上で終了コード 1（RED）。
- [ ] **Step 2:** 対応表どおりに置き換える。ゲートのキーは白いカード（`AppRadius.medium`、影は背景の形）に `ink` の文字。ゲートの「ちがうよ」・ロックの文は `error`。`ScrollView` の背景が `skyLight` になるよう、各画面の一番外側に背景を付ける（`LicenseView`・`AboutView` も）。
- [ ] **Step 3:** 同じコマンド → 0 行・終了コード 0（GREEN）。ユニットテスト全件 PASS。
- [ ] **Step 4: コミット**

### Task 3: コレクション

**Files:** Modify `app/HiraganaMatchingGame/Views/Characters/CharacterCollectionView.swift`

- [ ] **Step 1:** `check-direct-colors.py app/HiraganaMatchingGame/Views/Characters` → RED。
- [ ] **Step 2:** 対応表どおりに置き換え、`@Environment(\.colorScheme)` を消す。行ごとの色は 1 色にそろえる（`getGroupColor` を消し、呼び出し元を `grep -rn getGroupColor app/` で 0 件にする）。
- [ ] **Step 3:** 同じコマンド → GREEN。ユニットテスト全件 PASS。
- [ ] **Step 4: コミット**

### Task 4: 実績

**Files:** Modify `app/HiraganaMatchingGame/Views/Achievements/AchievementsView.swift`

- [ ] **Step 1:** `check-direct-colors.py app/HiraganaMatchingGame/Views/Achievements` → RED。
- [ ] **Step 2:** 対応表どおりに置き換え、`colorScheme` を消す。実績ごとの色は 1 色にそろえる（`iconColor` を消し、`grep -rn iconColor app/` で 0 件にする）。統計の 6 つのタイルは白いカードに `skyDeep` のアイコンと `ink` の数字。
- [ ] **Step 3:** `python3 scripts/check-direct-colors.py` → `Views/` 全体で 0 行・終了コード 0。物差し④の公式の式（`grep -rnE "Color\(red:|Color\.(pink|orange|blue|purple|green|gray|yellow|red)" app/HiraganaMatchingGame/Views | wc -l`）も 0。
- [ ] **Step 4: コミット**

### Task 5: 見た目の確認・CI・文書

**Files:**
- Modify: `.github/workflows/lint.yml`（`SwiftLint Analysis` の後に `python3 scripts/check-direct-colors.py` の step）
- Modify: `CLAUDE.md`（デザインの行に「`Views/` に直接色を書かない。`scripts/check-direct-colors.py` が CI で数える」）
- Modify: 設計書 6 章（PR6 の後の物差し④）、`docs/design/design-system.md` 4 章（物差しの行を結果に）
- Temp（コミットしない）: `app/HiraganaMatchingGameUITests/TempPR6UITests.swift`

- [ ] **Step 1: 一時 UI テストで撮る**（iPhone SE。Review Focus 1〜5）
  - 縦: コレクション（上・下）・実績（上・下）・ゲート・設定（上・下）・ライセンス・アプリについて・設定から開いたチュートリアル。
  - XXXL: ゲート・設定・コレクション・実績。
  - 横向き（起動前に `simctl shutdown` → `boot`、ウィンドウの幅 > 高さを assert）: ゲートで 0・消す・OK の `frame` がウィンドウの中、`isHittable`。
  - ダーク: `xcrun simctl ui <UDID> appearance dark` → 4 画面を撮る → `appearance light` に戻す。
  - iPad（iOS 26 以上のシミュレータ）縦: コレクション・実績。
  - いちばん最後に: ゲートで 3 回まちがえてロックの文を撮り、30 秒以上待ってから正しく答えて設定に入れることを assert。
  Expected: すべて合格。収まらない画面があれば、その Task に戻って直す（RED→GREEN は一時テストの `frame`）。
- [ ] **Step 2: 確認ページ（J1）** 前後を並べ、「この見た目で進めますか？」。答えを読むまで次に進まない。
- [ ] **Step 3:** 一時テストを消す。`lint.yml` に step を足す。文書を更新する。
- [ ] **Step 4: lint** — リポのルートで `brew upgrade swiftformat swiftlint` → `swiftformat .` → `swiftlint --strict`（0 件）→ `swiftlint lint --quiet --write-baseline .swiftlint-baseline.json` → 変更前の baseline と（ファイル, ルール, 文の先頭）の組で比べ、増えた組が 0。
- [ ] **Step 5:** `python3 -I -m unittest discover -s scripts/tests` PASS、ユニットテスト全件 PASS、`python3 scripts/check-direct-colors.py` 0 行。
- [ ] **Step 6: コミット**
