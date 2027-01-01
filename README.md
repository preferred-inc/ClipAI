# ClipAI

**⌘⌥.** でクリップボードの内容をAIに即座に聞けるmacOSアプリ。

Spotlight のように一瞬で現れて、一瞬で消える。それだけ。

## Demo

<!-- スクリーンショットやGIFをここに -->

## Install

1. [Releases](https://github.com/preferred-inc/ClipAI/releases) から `.dmg` をダウンロード
2. `ClipAI.app` を Applications にドラッグ
3. 起動 → メニューバーの ✦ から Settings → 送信先とモデルを選び、その送信先の API Key を設定

> 配布中の v1.0.0 のショートカットは **⌘⌥I** です。この README は開発中の版（⌘⌥.）に合わせて書いています。送信先の切り替え・履歴・システムプロンプトも v1.0.0 にはありません。

## Usage

1. テキストをコピー
2. **⌘⌥.**
3. 入力欄と送信先を確認して Enter。回答がストリーミング表示される

コピーした内容は送信前に編集できます。パネルを開いた後で送信先を変更した場合は、いったん閉じて開き直してください。

**Esc** で閉じる。パネル外をクリックしても閉じる。

## Features

- Spotlight風フローティングパネル
- Anthropic（既定）・OpenAI・Google Gemini のストリーミング応答
- メニューバー常駐（Dockに出ない）
- ネイティブ Swift/SwiftUI（軽量・高速）
- バックグラウンドでのクリップボード監視なし
- システムプロンプトの設定（翻訳・コード解説・要約のプリセットあり）
- 履歴の保存・全文検索・Markdown / JSON 書き出し・保存期間の設定

## Requirements

- macOS 13.0+
- 選択した送信先の API キー（利用料は各サービスの契約に従います）

既存の [Anthropic API Key](https://console.anthropic.com/settings/keys) とモデル設定はそのまま使えます。OpenAI と Google Gemini に直接送る場合は、それぞれのキーを設定してください。両方のモデルを 1 つのキーで使いたい場合は、送信先に Deftrouter を選び、専用キーで GPT と Gemini を切り替えることもできます。

## Build

```bash
git clone https://github.com/preferred-inc/ClipAI.git
cd ClipAI
xcodegen generate
xcodebuild -scheme ClipAI -configuration Release build
```

## Test

```bash
xcodegen generate
xcodebuild -project ClipAI.xcodeproj -scheme ClipAITests -destination 'platform=macOS' test CODE_SIGNING_ALLOWED=NO
```

## Release Build (署名 + DMG)

```bash
./scripts/build-release.sh --sign
./scripts/build-release.sh --notarize --apple-id=YOU --team-id=TEAM --app-password=PASS
```

## Privacy

- クリップボードは **⌘⌥. を押したときだけ** 読み取る
- 送信時に入力欄の内容と有効なシステムプロンプト、送信先専用のキーを、設定画面に表示されるホストに送信します。ゲートウェイを選ぶと、そのサービスを経由してモデルが処理します。エラー時に別の送信先へ自動転送しません。
- キーとモデルは送信先ごとに Mac の設定（UserDefaults）に保存されます。キーチェーンではありません。
- アナリティクス・テレメトリなし

配布版 v1.0.0 の [Privacy Policy](privacy-policy.md) は開発中の変更を含みません。

## License

MIT
