# ClipAI

**⌘⌥.** でクリップボードの内容をAIに即座に聞けるmacOSアプリ。

Spotlight のように一瞬で現れて、一瞬で消える。それだけ。

## Demo

<!-- スクリーンショットやGIFをここに -->

## Install

1. [Releases](https://github.com/preferred-inc/ClipAI/releases) から `.dmg` をダウンロード
2. `ClipAI.app` を Applications にドラッグ
3. 起動 → メニューバーの ✦ から Settings → API Keyを設定

> 配布中の v1.0.0 のショートカットは **⌘⌥I** です。この README は開発中の版（⌘⌥.）に合わせて書いています。履歴とシステムプロンプトも v1.0.0 にはありません。

## Usage

1. テキストをコピー
2. **⌘⌥.**
3. 回答がストリーミング表示される

プロンプト欄に質問を入力すれば、クリップボードの内容をコンテキストとして使える。
空欄のままなら要約・説明を自動で返す。

**Esc** で閉じる。パネル外をクリックしても閉じる。

## Features

- Spotlight風フローティングパネル
- Claude API ストリーミング応答
- メニューバー常駐（Dockに出ない）
- ネイティブ Swift/SwiftUI（軽量・高速）
- バックグラウンドでのクリップボード監視なし
- システムプロンプトの設定（翻訳・コード解説・要約のプリセットあり）
- 履歴の保存・全文検索・Markdown / JSON 書き出し・保存期間の設定

## Requirements

- macOS 13.0+
- [Anthropic API Key](https://console.anthropic.com/settings/keys)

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
- データはAnthropicのAPIにのみ送信される
- アナリティクス・テレメトリなし

詳細: [Privacy Policy](privacy-policy.md)

## License

MIT
