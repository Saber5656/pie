# ピー音スイッチ

発表中に、キーを押している間だけ放送禁止音風の「ピー」を鳴らすMac用アプリです。
Xの森のリポジトリとは独立しています。

## ダウンロード

[ピー音スイッチをダウンロード（Apple Silicon Mac）](https://github.com/Saber5656/pie/raw/refs/heads/main/dist/pie-macos-arm64.zip)

macOS 13以降のApple Silicon Mac向けです。ZIPを展開すると `ピー音スイッチ.app` が入っています。ソースからビルドする手順は下記を参照してください。

## 使い方

1. 展開した `ピー音スイッチ.app` を開きます。
2. スライドを表示します。
3. **Control + Option + B（⌃⌥B）を押し続ける**と鳴り、離すと止まります。

アプリの画面が前面にあるときは、スペースキー、または画面のボタンの長押しでも鳴らせます。
初期音量は15%。Macの出力先をそのまま使うので、発表前に会場のスピーカーで確認してください。

ウインドウを閉じてもメニューバーに常駐します。メニューから一時停止・停止・終了できます。
このアプリの画面でEscを押しても停止します。
一時停止するとグローバルショートカットの登録を解除します。

音声は独自生成の1,000Hz正弦波です。作品の音源は使用していません。
インターネット接続、ログイン、追加パッケージは不要です。

## ビルドと検証

macOS 13以降、Swift 5.9以降のCommand Line Toolsが必要です。

```sh
sh build.sh
swift run --build-system native BeepCoreChecks
dist/ピー音スイッチ.app/Contents/MacOS/CensorBeep --check-audio
open dist/ピー音スイッチ.app
```

`--check-audio` は無音で音声出力・高速な再押下・停止を検査します。
Command Line ToolsのみのMacでも検証できるよう、テスト実行にXCTestは使っていません。
GUI起動時に `--diagnostics` を付けると、キーの押下・解放と再生状態を標準出力に記録します。

配布アプリはアドホック署名で、AppleのDeveloper ID署名・公証はありません。
