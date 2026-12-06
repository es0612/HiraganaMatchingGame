# HiraganaMatchingGame — Claude Code 作業メモ

## ビルド・テスト
- Xcode プロジェクトは `app/HiraganaMatchingGame.xcodeproj`。`xcodebuild` は `app/` から実行する。
- ビルドだけなら `-destination 'generic/platform=iOS Simulator'`（同名シミュレータが複数あり `name=` は曖昧になる）。
- テストは UDID 指定: `xcrun simctl list devices available` で選び `-destination 'platform=iOS Simulator,id=<UDID>'`。
- 結果判定はコンソールでなく `xcrun xcresulttool get test-results summary --path <latest.xcresult>`（詳細は `xcodebuild-swift-testing` スキル）。
- zsh では `PIPESTATUS` は使えない。パイプせずログファイルへ出力して `$?` を読む。
- zsh は `$VAR` を単語分割しない。複数パスは配列 `FILES=(a b)` にして `"${FILES[@]}"` で渡す。`--include=*.swift` のようなグロブは必ずクォートする（`no matches found` で止まり、検証結果が黙って無効になる）。
- `GameViewModel` をテストで生成するときは `GameViewModel(isTestMode: true)`（実 Audio と asyncAfter を残さない）。
- `DataMigrationService` は `init(userDefaults:)` で UserDefaults を注入できる。テストは `UserDefaults(suiteName: UUID)` を渡し、`UserDefaults.standard` を触らない。
- アップグレード経路（旧 `StarUnlock_*` キーが起動後も残るか）は `scripts/verify-upgrade-path.sh <UDID>` で確認できる（#18）。
- シミュレータに UserDefaults を仕込むときは **アプリコンテナ内の plist** に直接書く。`xcrun simctl spawn <UDID> defaults write <bundle id>` はシミュレータ全体の Preferences に書かれ、アプリからは見えない。例外は OS 全体の設定で、「視差効果を減らす」は `xcrun simctl spawn <UDID> defaults write com.apple.Accessibility ReduceMotionEnabled -bool true` で効く（#34）。`xcodebuild test` はテスト後にシミュレータを shutdown するので、書き込む前に `simctl boot` と `simctl bootstatus <UDID> -b` で起動済みにする（起動していないと `device is not booted` で失敗する）。
- pbxproj の `INFOPLIST_KEY_*` は生成 Info.plist に**出力されないキーがある**（`UIBackgroundModes` / `CFBundleLocalizations` / `NSAppTransportSecurity` は出ない。#20）。Info.plist の設定を前提にするときは、ビルド済み `.app` の `Info.plist` を `plutil -p` で確認する。

## Lint
- `.swiftformat` / `.swiftlint.yml` はリポジトリルート。**swiftlint はルートから実行**（`app/` から実行すると既定ルールになる）。
- CI は brew 最新版を使う。整形前に `brew upgrade swiftformat swiftlint`。
- `swiftlint --fix` の後は `swiftformat .` を再実行し、両方をもう一度走らせて差分ゼロを確認。
- CI は `swiftlint --strict`。既存 warning は `.swiftlint-baseline.json` で凍結済みで、**新規違反だけ**が落ちる（#25）。既存 warning を減らしたら `swiftlint lint --quiet --write-baseline .swiftlint-baseline.json` で再生成してコミットする。
- pre-commit も SwiftFormat/SwiftLint を固定せず `language: system`（brew 最新）で呼ぶ（#17）。ただし 2026-11-01 時点で pre-commit はこの Mac に入っておらず、動いていない。入れると `trailing-whitespace` が Swift の空行のインデント（86 ファイル・約 1,750 行）を消すので、そのままは入れない。
- 空行のインデントが消えた Swift の差分は、git hook（`scripts/git-hooks/pre-commit` → `scripts/check-blank-line-indent.py`）が commit 前に止める。Edit ツールで書き換えると近くの空行のインデントが消えやすい。中の空行がインデント付きの書き方のファイルで、インデントなしの空行を足すと止まる（新しく書いたコードの空行も対象。過去の main 40 コミットでは 13 件）。止まったら `python3 scripts/check-blank-line-indent.py --fix` → `git add` → commit し直す。clone ごとに 1 回 `git config core.hooksPath scripts/git-hooks` で有効にする。意図した書き直しなら `git commit --no-verify`。スクリプトを直したら `python3 -I -m unittest discover -s scripts/tests` で判定部分のテストを走らせる。
- baseline は違反の文面ごと照合する。`function_body_length` などの文面には「currently spans 57 lines」のような行数が入るため、凍結済みの関数に 1 行足すだけで新規違反になる。修飾子は呼び出し側に付けるか、プロパティ・関数に切り出して、関数本体の行数を変えない（#34）。
- ビルド中の SwiftLint の Run Script は #111 で外した（`ENABLE_USER_SCRIPT_SANDBOXING = YES` のサンドボックスで swiftlint がソースを読めず、ローカルの `xcodebuild` が `No lintable files found` で止まっていた）。SwiftLint を実行するのは CI の `lint` ジョブと手元でルートから実行する `swiftlint` だけ（git hook は空行のインデント検査だけで、SwiftLint は動かさない）なので、ビルド中に戻さない。Run Script を足すときは、サンドボックスが読み取りを拒否する点を先に確かめる。

## コンテンツ仕様（PO 判断済み）
- ひらがなは現代仮名 46 文字。旧仮名「ゐ」「ゑ」は扱わない（#22）。
- 「を」で始まる今の言葉はないので、「を」は助詞の文（「ほんを よむ」「えを かく」）で出す。をとこ・をどり・をんなのような昔の書き方は使わない（PO 判断 2026-10-31、#72）。どのカードもラベルの単語に問題の文字が入っていること（濁点違いは不可。「け」に「げーむ」があった）は `CardWordContentTests` が検証する。
- 星: 実行時は `GameLogicService.calculateStars`。難易度別で、普通は正答率 100% = 3、80% 以上 = 2、60% 以上 = 1（簡単 100/90/80、難しい 100/75/50）。PO 判断で実行時の挙動を正とする（2026-10-10）。閾値は「以上」で判定する。スター計算はこの 1 箇所だけ（#57 で 90/70/50% 版と時間ボーナス版の未使用コピーを削除。時間ボーナス案は PO 判断で不採用）。プレイ中のヘッダーも `GameViewModel.currentPotentialStars` 経由で同じ関数を使い、分母は回答済みの問題数（#67 で `GameView` 内の普通モード固定のコピーを削除）。
- 行・レベル・解放スターの定義は `Models/HiraganaCatalog.swift` だけ（#21 で一本化）。レベルの見出し・説明文は `LevelProgressionService.levelTexts`（行数と同じ件数にする。足りないとそのレベルはレベル 1 の設定になる）。件数の一致と行名の重複なしは `HiraganaCatalogTests` が検証する（#62）。行名が重複すると `CharacterUnlockService` の `Dictionary(uniqueKeysWithValues:)` がトラップし、全テストが巻き添えでクラッシュする。そのときは `Fatal error: Duplicate values for key` をログで探す。
- 文字ごとの中身は Catalog とは別にある。文字集合やカードを変えるときは次も揃える: カード（`HiraganaItemRepository` の items）、カードのラベルの単語（`WordMappingRepository`）、絵文字（`EmojiRepository`）、文字ごとの代表の単語（`HiraganaItemRepository` と `CharacterCollectionView` に同じ表が 2 つ）、ヒント文（`GameLogicService`）、文字単体の読み（`SpeechSynthesizer`）。#72 では「を」1 文字で 6 か所を変えた。
- まちがいの選択肢（ダミー）からは、正解と見分けられないカードを除く（PO 判断 2026-11-22、#119 の方式 (a)）。除くのは、単語が問題の文字で始まるカード、「ん」「を」の問題ではその文字を含むカード、正解と同じ絵文字のカード。「か」の問題の「おかあさん」のように、途中に含むだけなら除かない。判定は `HiraganaItemRepository.isConfusable` の 1 か所で、`ConfusableDistractorTests` が全文字を総当たりで検証する（ダミーが 3 枚以上残ることも見る）。カードや絵文字を足したら、このテストで足りるか確かめる。
- 文字サイズの上限 XXXL（`appTextSizeLimit()`）は暫定ではなく仕様（PO 判断 2026-10-31、#34）。ひらがなのカードや絵文字はもともと大きく、アクセシビリティサイズ（AX1〜AX5）まで追従させても子どもが得るものが小さいため。上限を外してアクセシビリティサイズで縦積みにするレイアウトは作らない。App Store の Accessibility Nutrition Labels の「大きな文字」は対応として申告しない（基準は約 200% と理解しているが未確認）。

## 進め方
- main は Ruleset で保護されている（#32）：**PR 必須・直接 push 不可**、必須チェックは `lint`・`test`。作業は必ずブランチ → PR で行う。
- CI の `test` ジョブ（`.github/workflows/test.yml`）はユニットテストのみ。UI テストは main でも赤いため #43 が解決するまで対象外。
- PR 本文で、close しない issue の番号の前に `Closes` / `Fixes` / `Resolves` を書かない（否定文でも自動 close される）。`Refs #N` のみにする。
- リファクタや issue 解消の PR では、CLAUDE.md の中でその issue 番号や「重複」「未対応」の状態を書いている行を同じ PR で更新する。#21 PR2 では「行・レベル定義は 5 ファイルに重複」の記述が古いまま残り、後から別 PR (#63) で直した。マージ前に `grep -n "#<issue番号>" CLAUDE.md` で確認する。
- セッション冒頭は `/daily-issue-triage`。仕様判断（実装が正 or テストが正）は AskUserQuestion でまとめて聞く。
- リリース後は、配信を iTunes Lookup（`https://itunes.apple.com/lookup?bundleId=com.asapapalab.HiraganaMatchingGame&country=jp`）で確認してから、ASC で紐付けた build のコミットに `vX.Y.Z` の注釈付きタグを付けて push する。1.0 はタグがなく、どのコミットからビルドしたか追えなかった（v1.0.1 から運用）。
- タグを付けたら**同じタイミングで `MARKETING_VERSION` を次のパッチに上げる PR を出す**（グローバルスキル `~/.claude/skills/release-version-bump-check`。リポには入っていない）。Xcode Cloud の `Default` ワークフローは「main の `app/` 配下が変わったら Archive → ASC へアップロード」なので、上げ忘れると承認済みバージョンのビルドが ITMS-90186 / 90062 で弾かれる（#52：docs だけの PR でも build 50〜52 が作られていた。2026-09-29 に開始条件を `app/` に限定）。ビルド番号は Xcode Cloud が振るので pbxproj の `CURRENT_PROJECT_VERSION` は触らない。
- 上げ忘れは CI の `version-check`（`.github/workflows/version-check.yml` → `scripts/check-marketing-version.sh`、#55）が `app/` を変える PR で検出する。比べる相手は最新の `v*` タグと iTunes Lookup の公開中バージョンの大きいほう。ASC で「配信準備完了」のまま公開していない期間はどちらにも出ないので検出できない。必須チェックではない（paths で絞っているため）。リリース後、bump の PR がマージされるまでは `app/` を変える他の PR もすべて赤になるが、これは意図した動き（先に bump をマージして rebase する）。
- ASC のメールや Xcode Cloud のビルド失敗は、原因を推定したまま対処案を出さない。ASC の Xcode Cloud 画面（ワークフローの開始条件・ビルド履歴）を claude-in-chrome で読んで事実を確定してから選択肢を出し、設定の変更は承認を取ってから行う。同じ開発者アカウントの他アプリもビルド履歴を読み取りで横断確認できるが、ITMS 番号まで確認できていないものは「可能性が高い」と書く。
- ASC の警告メールは、Claude に接続された Gmail には届かない（2026-10-10 に過去 60 日分の Apple/ITMS メールが 0 件）。「警告メールが来ていない」は Gmail では判定できないので、ASC の画面で確認する。
- #18（旧キー削除で実績が消える）は #35 で方針 1 対応済み。残る二重管理の判断は #36。DataMigrationService を触るときは先に #36 を読む。

## テストクラッシュ調査の手がかり
- xcresult が名指しするテストは「巻き添えの被害者」であることがある。複数テストが同じ `UserDefaults.standard` キーを共有すると、片方が完了フラグを立てた瞬間に他方が `.first!` で落ち、並走中の全テストを巻き込む。クラッシュのメッセージ本文は xcresult に入っておらず、`~/Library/Logs/DiagnosticReports/<App>-*.ips`（JSON、`faultingThread` の frames）を読む。
- 共有状態が原因かは `@Suite("...", .serialized)` を一時的に付けて 2 回連続実行し「毎回同じ結果」になるかで切り分ける。確定したら `.serialized` は外し、根本対処（UserDefaults 注入など）だけ残す。
- 並列実行時だけランダムに落ち、共有 UserDefaults キーの切り分けで説明できないときは `xcodebuild test -enableThreadSanitizer YES`（`-derivedDataPath` / `-resultBundlePath` は通常実行と分ける）でデータ競合を直接検出する。件数は `grep -c "WARNING: ThreadSanitizer" <log>`、競合箇所は `SUMMARY: ThreadSanitizer` 行で見る。直したら「TSan 0 件」と「CI 3 回連続緑」の両方で確認する（#48）。
- 閾値アサーション（例: `> 400`）を書く/直すときは、実データ件数（例: 185 件）に対して一度も満たされたことのない無意味な閾値になっていないか確認する。
- CI の `test` が途中で一斉クラッシュしても、アプリのコードが main と同じ PR（docs だけの変更など）なら、PR ではなく main に元からある不安定さを疑う。失敗したジョブだけを再実行し、再発は #36 に追記する（失敗 run から自動起票した issue は #36 の重複として close する。#59）。
- CI の緑は「pass」の表示だけで判断しない。ログの `Test run with N tests` で実行件数（2026-10-18 の main で 174 件）を確かめてからマージする。途中でクラッシュした後の再実行は、全件走ったかどうかが表示からは分からない。
- マージ前に、そのブランチの**すべてのコミット**の Unit Tests を `gh run list --branch <branch> --workflow test.yml` で見て、途中に失敗があれば `gh run view <id> --log-failed` で理由を確かめる。追加コミットで緑になっても、時々落ちるテストが隠れていることがある（#89：最初のコミットで新しいテストが「1.0 秒未満」の判定を CI で 1.47 秒にして落ちていたのに、最後のコミットの緑だけ見てマージした。#91 で直した）。時間で判定するテストは、しきい値と壊れたときにかかる時間の差を大きく取る。
- CI にはクラッシュレポート（`.ips`）が残らないので、落ちた場所は特定できない。原因を推定のまま書かず「落ちた場所は未確認」と明記し、#36 には事実だけを残す。

## トークンを扱うコマンド
- `gh secret set` のようにトークンを標準入力から読むコマンドは、記録に残る Bash 経由で実行・案内せず「通常のターミナルで実行してください」と明示する。

## 実装の注意
- VoiceOver の読み上げ文は `Utils/AccessibilityText.swift` に集め、文言はユニットテストで確かめる。ラベルが実際の読み上げ対象に乗っているかは、一時的な XCUITest で `app.buttons.allElementsBoundByIndex.map(\.label)` を書き出して確認する（#34）。要素を数えるアサーションは添字アクセスを避け、`app.staticTexts.matching(NSPredicate(...)).count` を使う（添字アクセスは並行する画面更新で `No matches found for Element at index N` という不安定な失敗になる）。ゲーム画面で実際に使われるのは `GameView` から辿れる部品で、`GameContentView` / `GameControlsView` / `GameOverlayView` / `GameFeedbackView` / `GameHeaderView` は未使用だったので削除済み（#24、#103）。
- 設定画面は保護者ゲート（`Views/Settings/ParentalGateView.swift`。漢数字のたし算に 0〜9 のボタンで答える）の奥にある（#113）。ゲートは `AppScreen.parentalGate` で、シートにしない。設定を開くたびに毎回出し、通ったことは覚えない。3 回続けてまちがえると 30 秒ロックする（PO 判断 2026-12-03、#143）。最後のまちがいから 10 分たったら回数を数え直す。ゲートは開くたびに ViewModel を作り直すので、まちがいの回数とロックの終わる時刻だけは `ParentalGateLockStore`（UserDefaults）に持つ（メモリだけだと「戻る」で開き直すとロックが外れる）。#14 の広告はこの奥（設定画面）にだけ出す。UI テストで設定画面に入るときは、画面の問題を読んで答えを入れる必要がある。UI テストでわざと 3 回まちがえると、そのシミュレータに 30 秒ロックが残る。
- iPhone でも横向き（左右）を許可している（pbxproj の `INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone`。シミュレータで実際に回ることを 2026-12-01 に確認）。新しい画面は、縦向きの SE・XXXL に加えて、横向きの SE でも全部のボタンが押せるかを確かめる。#113 の保護者ゲートは横向きで 0・消す・OK の段が画面の外に出ていて、最終レビューで初めて見つかった（収まらないときだけスクロールする `ViewThatFits` で直した）。横向きの画面を XCUITest の `app.screenshot()` で撮ると、横向きの中身が縦長の画像に崩れて写る（2026-12-03、iOS 26.5 の SE。#143）。見た目は `xcrun simctl io <UDID> screenshot` で撮り、収まりは要素の `frame` とウィンドウの `frame` で判定する。
- 色・角丸・影・文字は `app/HiraganaMatchingGame/DesignSystem/` の共通定義（`AppPalette`・`AppRadius`・`appCardShadow()`・`AppFont`）を使う（#74）。`Views/` に色を直接書かない（`Color.red`・`.secondary`・`colorScheme` の分岐・グラデーションなど）。`scripts/check-direct-colors.py` が CI の `lint` ジョブで数え、1 行でもあれば落ちる（#74 PR6 で 0 行にした。テストは `scripts/tests/test_check_direct_colors.py`）。補助の文字は `ink` を薄めずに `inkSoft` を使う。決まりは `docs/design/design-system.md`。色を足したら `AppPaletteTests` にコントラスト比の組み合わせを足す。`sky` の上に白い文字を置かない（2.56:1）。
- キャラ「もっちー」の画像は `MocchiExpression`（4 表情）と `MocchiArt` の名前で使い、`Image("...")` に名前を直接書かない（#74 PR2）。作り直し方（Gemini の同じチャット → `scripts/design/mocchi-expressions.sh`）は `docs/design/design-system.md` の 5 章。もっちーには眉毛を描かない（PO の確認 2026-12-05）。
- チュートリアルは `TutorialViewModel`（もっちーと解く練習の 1 問。星・進み具合・コレクション・実績には触らない）と `TutorialView`（入口は `TutorialEntry`。初回だけ「あそぶ」でレベル 1 に入り、設定から開いたときは「とじる」で閉じる）（#74 PR3）。文言を変えたら `TutorialViewModelTests` の 30 字の上限（設計書 6 章の物差し①）を見る。UI テストで初回のチュートリアルを出すには、`xcrun simctl uninstall <UDID> com.asapapalab.HiraganaMatchingGame` でアプリを消してから走らせる。横向きの UI テストは、シミュレータが向きを変えないまま縦で走って合格することがある（2026-12-06）。ウィンドウの `frame` の幅が高さより大きいことを assert する。回らなかったときは `simctl shutdown` → `boot` の後に回った（2026-12-06、iOS 26.5 の SE で 1 回だけ観測）。
- ホーム（`LevelSelectionView`）のカードの中身は `LevelCardModel`（行の 1 文字目・行の文字・あと何こで開くか・読み上げ文）に集め、`LevelCardModelTests` が検証する（#74 PR4）。下に固定したメニューの帯（`HomeMenuBar`）のボタン名「コレクション」「実績」「設定」は UI テストが探すので変えない。ロック中のカードは `.disabled` にして VoiceOver に「押せない」と伝え、ボタンの形は自前の `LevelCardButtonStyle` にする（`.buttonStyle(.plain)` は押せないときに中身を薄くし、行の文字が読めなくなった）。画面全体に `.accessibilityIdentifier` を付けるときは `.safeAreaInset` より前に付ける（後ろに付けると、差し込んだ帯のボタンの識別子まで上書きされた）。横向きの UI テストでスクロールを戻すときは `app.swipeDown()` ではなく `app.scrollViews.firstMatch.swipeDown()` を使う（`app.swipeDown()` は画面の上の端から引き、通知センターを下ろした。2026-12-06）。
- ゲーム画面の場面（出題・まちがいを見せる・ほめる・おわり）は `GamePhase`、もっちーの表情と吹き出しの文は `GameMocchiLine`（`Views/Game/GameScreenState.swift`、`GameScreenStateTests`）、終了画面の中身は `GameEndModel`（`GameEndModelTests`）で決める（#74 PR5）。終わったら答えの表示に関係なく終了画面を出し、`selectAnswer` は終わった後の答えを受け付けない（時間切れ。#141）。「つぎの レベル」は今回の星ではなく、次のレベルが開いているときだけ出す。ゲーム中と終了画面のボタン名「もどる」「もういちど」「つぎの レベル」は UI テストが探す。iPhone の横向き（`GameLayout.isWide`: 高さが compact かつ幅 > 高さ）では、カードと選択肢を横に並べる（前の判定「幅が regular かつ高さが compact」は大きい iPhone にしか当たらず、SE の横向きは縦に積んだまま選択肢が下の帯の裏に隠れた。iPad の横向きは高さが regular なので縦の並べ方のまま）。入れ物（`ViewThatFits` や `VStack`）に `.accessibilityIdentifier` を付けると中の部品の識別子が上書きされるので、識別子は部品そのものに付ける（`ゲーム画面`・`ゲームエリア` を外した）。カードの影は背景の形だけに付ける（入れ物に `appCardShadow()` を付けると、中の文字にも影が乗る）。
- アプリは明るい表示に固定している（`appLightAppearance()`。`ContentView` の外側の `ZStack` と `TutorialView` に付けている。PO 判断 2026-12-05、#74）。シートを足したら、シートの中身にも付ける。OS が出す起動画面とアラートは pbxproj の `INFOPLIST_KEY_UIUserInterfaceStyle = Light` で明るくしている（生成された Info.plist に出ることを確認済み。`AppAppearanceTests`）。ダークモードの端末で明るく出るかは、`xcrun simctl ui <UDID> appearance dark` にしてから撮って確かめる。
- 文字サイズ（Dynamic Type）は、アプリ全体を `appTextSizeLimit()`（`Utils/AppTextSize.swift`）で XXXL までに制限している。`ContentView` の `NavigationStack` に 1 か所付け、シート（`TutorialView`）は環境を引き継がないことがあるので中身にも付けている。起動画面（`LaunchView`）は `NavigationStack` の外（兄弟）にあるので、自分で付けている（#74 PR2 の最終レビューで、AX5 で横並びに落ちてキャッチコピーが幅 50pt になっていた）。シートや `NavigationStack` の外の画面を足したら同じ修飾子を付ける。見え方は、一時的な XCUITest で `app.launchArguments` に `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryXXXL`（最大は `UICTContentSizeCategoryAccessibilityXXXL`）を渡し、`XCTAttachment(screenshot:)` を `xcresulttool export attachments` で取り出して確かめる。幅の狭い iPhone SE でも撮る（#34）。
- closure を `[weak self]` にすると deinit が実際に起きるようになり、deinit は最後の参照を手放したスレッド（`Task` の完了先など）で走る。メイン RunLoop に登録した `Timer` の `invalidate()` は別スレッドから呼ばない（#31 でヒープ破壊 → 全テスト巻き添えクラッシュになった）。
- 「音が出ない」不具合は、UI のハンドラから末端の API 呼び出しまで追い、実際に何を鳴らしているかを確かめてから原因を書く。環境や消音スイッチを先に疑わない（#73 では消音モードを原因と推定して、質問をやり直した）。音のボタンは `SpeechSynthesizer` で読み上げる（#78）。`AudioPlayer.generateMockAudio` と `generateBeepSound` が作るのはヘッダーのない生の波形データで、`AVAudioPlayer(data:)` では再生できない（`EffectPlayer` の同じ作りのデータは iOS シミュレータでも `1954115647` で失敗。#83）。効果音は `EffectPlayer.generateEffectSound` が WAV ヘッダーを付けて返し、`EffectSoundPlaybackTests` が 5 種類の読み込みを検証している（#83）。`AudioPlayer` 側はまだヘッダーなしのままで、レベル開始時の先読み（`preloadAudioForLevel`）と、単語が見つからないときの予備の再生（`GameViewModel` の `playAudio(for:)`）が通る。
- 「鳴らない・出ない」系は、直し方を決める前にシミュレータで実測する。対象を一時的に `private` から外し、使い捨てのテストで読み込みの成否や長さを数字で確かめる（#83 では効果音 5 種類がすべて読み込みエラーだと分かった）。測り終えたら `private` を戻し、使い捨てのテストは消す。シミュレータで分かるのは「読み込めるか・長さが合うか」までで、耳で聞こえるかは実機でしか確かめられない。そのため、修正の PR は `Refs #N` にし、issue は validating で残す。
- 実機確認を PO に渡す前に、グローバルスキル `ios-device-check`（リポには入っていない）で、ペアリング済みの iPhone を Claude が動かす。アプリは `.dev` の別アプリとして入れて、終わったら消す。見た目（絵文字・画面・文言）とテストは Claude が実機で確かめ、PO には耳と消音スイッチの項目だけをチェック表 1 枚で渡す。読み上げの速さは時間を測っても揺れが大きく判断できないので、耳の項目に残す（2026-11-28、v1.0.4）。
- 実機でのテストは、合格の表示だけで「確認済み」と書かない。実行件数を見て、0 件なら「未確認」と書く。`-only-testing` では、ファイル直下に書いたテスト関数が選べず 0 件になることがある（2026-11-28、v1.0.4 の実機で #112 が 2 回とも 0 件だった）。
- 読み上げの呼び出しをテストで確かめるときは、`SpeechSpeaking` を実装した記録用クラス（`SoundButtonSpeechTests` の `RecordingSpeech`）を `AudioManager(isTestMode: true, speech:)` に渡す。
- `AudioPlayer.sessionCategory` は `.ambient`（消音スイッチに従う。#20）で、`AudioLifecycleTests` が検証している。PO 判断（2026-11-01、#73）で、音のボタンの読み上げだけは消音中でも鳴らす方針に変わった。PR #88 で読み上げをアプリのセッションから切り離し（`AVSpeechSynthesizer.usesApplicationAudioSession = false`）、アプリのセッションは `.ambient` のまま。`AudioLifecycleTests` が両方を検証している。消音中に声が出るかは実機でしか確かめられず、未確認（#73 は validating）。BGM と効果音は消音に従う（効果音は PO 判断 2026-11-10、#83）。読み上げは設定の「効果音」にも従わず、効果音を OFF にしても鳴る（PO 判断 2026-11-28、#127）。読み上げの速さは `SpeechSpeaking.setSpeedMultiplier` に**倍率**（1.0 = Apple の既定 `AVSpeechUtteranceDefaultSpeechRate` = 0.5）で渡す。`AVSpeechUtterance.rate` は 0.0〜1.0 の絶対値で 1.0 が最大なので、倍率をそのまま入れると最大の速さになる（#127 まではそうなっていた）。`SpeechSettingsTests` が検証している。
