# RELEASE v1.0.8

> ステータス: 準備中（2027-01-01 に App Store Connect へ 1.0.8 の版・What's New・build 100 を入れて読み戻した。画像の入れ替えは作業中。審査には未提出）。`asc-submission-prep` の入力元。
> 範囲: `v1.0.7`（b06fdda）→ main（540be14）。目的はストア画像の入れ替え（#188）。`app/` の差分は `MARKETING_VERSION` の 6 行だけで、アプリの動きは 1.0.7 と同じ。

## ビルド
- MARKETING_VERSION: 1.0.8（ストアの公開中は 1.0.7。2027-01-01 に iTunes Lookup で確認。配信 2026-12-29T18:06:04Z）
- 紐付けるビルド: **build 100**（7dbe10e。check-runs で Archive - iOS と `test` が成功。ASC の TestFlight で 1.0.8 (100)「提出準備完了」、内部グループ shinya に入っているのを読んだ〔2027-01-01〕）

## What's New

### ja（PO 承認済み 2027-01-01、カード「画像だけで作る」）
ストアの紹介画像を新しくしました。アプリの内容は、前回のバージョンと同じです。

## 提出前チェック
- [x] `MARKETING_VERSION` 1.0.8 > ストアの公開中 1.0.7（iTunes Lookup、2027-01-01）
- [x] What's New の案に絵文字なし
- [x] 広告 SDK なし（`GoogleMobileAds`・`AdMob` を `app/` で検索して 0 件）
- [x] `git diff v1.0.7 origin/main -- app/` は `MARKETING_VERSION` の行だけ（画面・保存データの変更なし）
- [x] 7dbe10e の CI（`test`）と Xcode Cloud の Archive が成功
- [x] 画像 10 枚の大きさ（iPhone 1320×2868、iPad 2064×2752）と、見本（PO がカードで選んだもの）との画素の一致
- [x] 年齢制限の質問は全 7 ステップを読み、未回答なし（2027-01-01、閲覧だけ。「キャンセル」で閉じた）
- [x] What's New を PO が承認した（2027-01-01。版の作成・画像の入れ替えも同じカードで OK）
- [ ] ASC に 1.0.8 を作り、What's New・画像・build 100 を入れて読み戻した
- [ ] 提出の直前に `git diff --stat 7dbe10e origin/main -- app/` が 0 行

## ストアのスクリーンショット
- `docs/submission/screenshots/v1.0.8/` の `iphone/`・`ipad/` の 5 枚ずつに入れ替える（PO 判断 2026-12-31）
- 今入っている 5 枚（`docs/submission/screenshots/v1.0.5/`）は消す。元の画像はリポに残っている

## ASC に書き込んだもの（2027-01-01。再読み込みして読み戻した）
| 項目 | 入れたもの | 読み戻し |
|---|---|---|
| バージョン | 1.0.8 を作った | サイドバーに「1.0.8 提出準備中」 |
| What's New（ja） | 上の承認済みの文面 | 全文一致 |
| ビルド | 100（1.0.8） | ビルド欄に「100 / 1.0.8」。輸出コンプライアンスの質問は出なかった |
| App Review のメモ・連絡先 | 変えていない | メモ 103 字、連絡先 4 欄とも引き継がれている |
| リリース方法 | 変えていない | 承認後に自動でリリース・段階的リリースなし・既存の評価を維持 |

## 配信後にやること
- [ ] iTunes Lookup で 1.0.8 の配信と、新しい画像を確認
- [ ] build 100 のコミット **7dbe10e** に `v1.0.8` の注釈付きタグ（Mac から push）
- [ ] `MARKETING_VERSION` を 1.0.9 に上げる
- [ ] #188 を閉じる（画像が ASC に入った時点で閉じてよい）
