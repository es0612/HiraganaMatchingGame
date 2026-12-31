# v1.0.8 のストア画像（#188）

- `iphone/`（1320×2868）と `ipad/`（2064×2752）に 5 枚ずつ。1〜3 枚目は白いおもちの帯、4〜5 枚目は「あ〜わ」のカードが横につながる
- 文: ①きいて、 ②えらんで、 ③できたね！ ④あ行から、1 行ずつ ⑤おぼえた 文字が ふえていく
- `raw/` は素材の画面。7dbe10e（1.0.8、画面と単語は配信中の 1.0.7 と同じ）を、日本語に設定した iPhone 17 Pro Max と iPad Pro 13 インチ（M5）の Simulator で撮った（レベル 1〜3 を遊び、星 3・3・2）
- 拡大した部分も `raw/` の画面からの切り抜きで、描き直していない。黄色い輪・もっちー・帯・カードの並びは画像用の飾り
- PO 判断（2026-12-31）: 5 枚とも作り直した案にする。5 枚目だけを差し替える案は使わない。App Store Connect には、1.0.8 の申請準備のときに入れる

## 作り直し方
1. `scripts/store-images/capture-uitest.swift.txt` を `app/HiraganaMatchingGameUITests/StoreShotsTemp.swift` に置いたブランチで、Simulator Check を `only_testing=HiraganaMatchingGameUITests/StoreShotsTemp/testStoreShots`、`device=iPhone 17 Pro Max` と `iPad Pro 13` で流す。main の設定のままだと画像が 1000px に縮み、端末も英語になる。ブランチの側だけ `sips -Z 1000` を外し、boot の後に `AppleLanguages`（ja-JP）・`AppleLocale`（ja_JP）を書いて再起動し、`simctl status_bar override --time 9:41` を足す
2. 取り出した画面を `raw/` に、`question`・`tutorial`・`end`・`home`・`collection` の名前で置く。`question` は「あ」の問題を選ぶ。黄色い輪は位置が決め打ちなので、正解の絵（iPhone は左、iPad は右）に合うように `iphone.html`・`ipad.html` の `ring` を直す
3. `node scripts/store-images/render.mjs <出力先>`。出力先を省くと、このフォルダの画像を上書きする。使った版は playwright 1.63.0・@fontsource/m-plus-rounded-1c 6.0.1
