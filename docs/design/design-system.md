# Hiragana Matching Game デザインの決まり（v1.0）

最終更新: 2026-12-05（#74。2025-09 の v0.1 は、当時の見た目を書き起こしたもので、この版で置き換えた）

設計書: `docs/superpowers/specs/2026-12-05-74-kid-friendly-redesign-design.md`

## 1. 世界観

- 絵柄は「B ポップ」。青い背景・白いおもちのキャラ「もっちー」・黄色い「あ」カード。フラットでくっきりした形にする。
- 対象は 4〜7 歳。文字を読めない子でも、絵と声で進められることを優先する。
- **画面はいつも明るい表示にする**（ダークモードに追従しない。PO 判断 2026-12-05）。
- グラデーションは使わない。色は平らに塗る。
- 問題カードの絵（Apple の絵文字）は変えない。新しい部品は、絵文字と並べて浮かないかを確かめる。

## 2. 色（`AppPalette`）

| 名前 | 値 | 使う所 | 載せる文字 |
|---|---|---|---|
| `sky` | #3FA9F5 | 画面の背景の主役 | `ink`（5.35:1） |
| `skyLight` | #E6F4FE | カードの下地・広い背景 | `ink`（12.21:1） |
| `skyDeep` | #1A6FC0 | 白い文字を載せるボタン | `white`（5.15:1） |
| `sunny` | #FFD54A | 「あ」カード・星・強調 | `ink`（9.69:1） |
| `ink` | #1E2A5A | 文字 | — |
| `inkSoft` | #5B6488 | 補助の文字（説明・まだ開いていない項目）。`ink` を不透明度で薄めずにこれを使う | `white` の上 5.80:1、`skyLight` の上 5.17:1 |
| `cheek` | #FF8FA3 | ほめる演出・正解のきらめき | `ink`（6.33:1） |
| `white` | #FFFFFF | カード・吹き出し | `ink`（13.69:1） |
| `success` | #1E7F45 | 正解 | `white`（5.03:1） |
| `error` | #C93545 | まちがい | `white`（5.15:1） |

- **`sky` の上に白い文字を置かない（2.56:1 で、大きな文字の基準 3:1 にも届かない）。白い文字のボタンは `skyDeep` にする。**
- 文字と背景はコントラスト比 4.5:1 以上（大きな文字は 3:1 以上）。比は `ContrastRatio.between` で計算し、`AppPaletteTests` で確かめる。色や組み合わせを足したら、このテストに足す。
- SwiftUI では `AppPalette.sky.color` のように使う。

## 3. 形と文字

- 角丸（`AppRadius`）: `large` 28（画面の大きなカード・シート）／`medium` 18（選択肢のカード・ボタン）／`small` 12（小さなバッジ・タグ）。
- 影は 1 種類: `appCardShadow()`（`ink` の 18%、ぼかし 2、下に 4）。
- 文字: `AppFont.rounded(.title)` のように、SF Rounded の太字で、Dynamic Type の段階（`Font.TextStyle`）を指定する。固定の大きさ（`size:`）は、ひらがなのカードのような絵として見せる文字だけに使う。
- 文字サイズの上限は XXXL（`appTextSizeLimit()`）。

## 4. 使い方

- 新しく書く画面・書き直す画面は、`app/HiraganaMatchingGame/DesignSystem/` の共通定義を使い、`Color(red:` や `Color.pink` を直接書かない。
- 物差し: 画面のコードに直接書いた色の行数（2026-12-05 時点で 122 行）を、PR6 の後に 0 にする。→ PR6（2026-12-06）で 0 行。`scripts/check-direct-colors.py` が CI の `lint` ジョブで数え、1 行でもあれば落ちる。
- 明るい表示への固定は `appLightAppearance()`。`ContentView` の外側の `ZStack` と `TutorialView` に付けている。シートを足したら、シートの中身にも付ける。
- OS が出す起動画面とアラートは、pbxproj の `INFOPLIST_KEY_UIUserInterfaceStyle = Light` で明るくしている（`AppAppearanceTests` が検証）。
- `colorScheme == .dark` の分岐は通らなくなった。PR6 ですべての画面から消した。

## 5. もっちー（キャラ）

- 表情は `MocchiExpression` の 4 つ: `normal` ふつう／`happy` にっこり（正解）／`cheer` おうえん（まちがい・はげまし）／`think` かんがえる（ヒント）。画面では `MocchiView(expression:size:)` で出す（飾りなので読み上げない。読み上げが要る場面は `AccessibilityText` に文を足す）。
- 表情以外の絵は `MocchiArt`: `holdingCard`（「あ」カードを持つ姿。起動画面）／`appIcon`（アイコンと同じ絵。「アプリについて」）。
- もっちーには眉毛がない（PO の確認 2026-12-05。眉毛のある「かんがえる」を作り直した）。表情を足すときも眉毛を描かない。
- 白い体は白い背景に溶ける。吹き出しやカードの上に置くときは `skyLight` などの色の上に置く（PR3 で決める）。
- 画像は 900px の正方形（起動画面の最大 280pt × 3 倍 = 840px を上回る大きさ）。四隅が透明なこと、足元が下から 4% にそろっていること、絵の中に閉じた大きな透明部分がないことを `MocchiAssetTests` が見ている。

### 作り直し方

1. Gemini の、アイコンを作ったチャット（「Hiragana App Icon」）で表情を頼む。同じチャットのほうが顔がそろう。頼む文と、眉毛を消した編集の頼み方は #74 のコメント。
2. 原画を `docs/design/redesign-2026-12/mocchi-<表情>.jpeg` に置き、`scripts/design/mocchi-expressions.sh` を実行する。4 枚に共通の枠で切るので、体の大きさと足元がそろう（1 枚ずつ切ると、腕を広げた表情だけ体が小さくなる）。
3. 切り抜きは `scripts/design/cutout-foreground.swift`（macOS の Vision）。ふちを 2px 内側に縮め（元の背景の青が混ざるため）、絵の中の閉じた部分（「あ」の輪の中など）を元の絵で埋める。背景と同じ色の閉じた部分（手と体のすき間）は透明のまま残す。
4. ダークのアイコンは、明るい原画を抜いて `ink`（#1E2A5A）に重ねる（`--background 1E2A5A`）。ティンテッドは `scripts/design/tinted-icon.swift <明るい> <ダーク> <出力>` で、ダークを灰色にして明暗の幅を広げる（「あ」と背景を黒、カードともっちーを白に近づける）。ただ灰色にするだけだと、29px で細い「あ」の線がカードと混ざって読めなかった（PO の確認 2026-12-06。「あ」を太くする `--thicken` も試したが、大きいサイズで字がつぶれるので使わない）。
