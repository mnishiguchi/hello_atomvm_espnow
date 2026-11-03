# hello_atomvm_espnow_gateway

Raspberry Pi 4（Nerves）と 2 台の XIAO ESP32-C5（AtomVM）をつなぎ、
USB シリアルと ESP-NOW を使って `PING <seq>` → `PONG <seq>` を往復させる実験用リポジトリです。
将来の `papa_link_lite` に必要なゲートウェイの仕組みを、小さな構成で先に検証します。
当面は **ESP32-C5 のみ**を対象とし、ESP32-S3 との互換性試験は PoC 完了後に検討します。

> **現在の状態：実機検証前の実装案**
>
> Elixir の中継処理と応答処理、ESP-IDF 5.x 向け ESP-NOW NIF、USB シリアル処理、
> Nerves クライアント、ビルド補助スクリプトを用意しました。
> カスタム AtomVM ファームウェアのコンパイルと実機での往復通信は、まだ確認できていません。

```text
  Raspberry Pi 4                XIAO ESP32-C5             XIAO ESP32-C5
  Nerves ホスト                AtomVM ゲートウェイ         AtomVM ノード
  [PING 42] --USB シリアル--> [データを中継] --ESP-NOW--> [PING → PONG]
  [PONG 42] <--USB シリアル-- [データを中継] <--ESP-NOW-- [PONG 42]
```

## 構成

| ディレクトリ | 役割 |
| --- | --- |
| `apps/nerves_host/` | Raspberry Pi 4 側の Nerves アプリ。USB シリアルで要求を送信し、応答時間を計測する |
| `apps/atomvm_gateway/` | USB シリアルと ESP-NOW の双方向中継。UART の受信データを行単位に組み立てる |
| `apps/atomvm_node/` | ESP-NOW で受け取った `PING` を検証し、`PONG` を返信する |
| `components/wire_protocol/` | 共通の ASCII プロトコルと、UART 受信データの行バッファ |
| `components/esp_now/` | ESP-IDF 向けのカスタム NIF と、共通の Elixir API |
| `scripts/` | ホスト上のテスト、コンポーネントの配置、ファームウェアのビルドと書き込みの補助 |
| `docs/` | アーキテクチャ、開発手順、ハードウェア、ロードマップ、検証記録 |

3 つのアプリは独立した Mix プロジェクトです。Nerves と AtomVM ではビルド環境が異なるため、Umbrella にはしていません。

## まずホスト上で試す

```sh
make check
make demo
make test
```

ここでは通信処理の一部をホスト上で検証します。USB 接続や ESP-NOW 無線通信の動作確認にはなりません。
`make demo` と `make test` の実行には Elixir が必要です。

## 使用する機材とバージョン

- Raspberry Pi 4（Nerves、`MIX_TARGET=rpi4`）
- Seeed Studio XIAO ESP32-C5 を 2 台（ゲートウェイ用とノード用）
- Raspberry Pi とゲートウェイをつなぐ USB ケーブル、ノード用の電源
- AtomVM `v0.7.0-beta.0`、対応する ESP-IDF 5.x（実際に使用したバージョンは検証時に記録する）
- ESP-NOW：2.4 GHz、固定チャネル 6、初期段階はブロードキャスト（相手の MAC アドレスの事前設定は不要）

## 実機での確認手順

### 1. カスタム AtomVM ファームウェアをビルドする

```sh
# AtomVM ソースは v0.7.0-beta.0 をチェックアウトしておく
export ATOMVM_REPO="$HOME/atomvm/AtomVM"
# 必要に応じて . "$HOME/esp/esp-idf/export.sh" で ESP-IDF を有効にする
./scripts/build_custom_firmware.sh   # ESP32-C5 が既定
```

**注意：これらのスクリプトはビルドのみ行い、実機への書き込みは行いません。**
書き込み前に ESP32 のターゲット、シリアルポート、対象イメージを確認してください。
詳しくは [ネイティブコンポーネント](components/esp_now/README.md) と [開発手順](docs/development.md) にまとめています。

### 2. AtomVM アプリケーションを書き込む

```sh
./scripts/flash_application.sh node /dev/ttyACM0
./scripts/flash_application.sh gateway /dev/ttyACM1
```

先に **ESP-NOW NIF を組み込んだカスタム AtomVM ファームウェア**を実機へ導入してください。
`flash_application.sh` は `.avm` アプリケーションだけを書き込みます。
シリアルポート名は接続する機材や環境によって異なります。

### 3. Raspberry Pi 4 の Nerves を起動する

```sh
cd apps/nerves_host
export MIX_TARGET=rpi4
mix deps.get
mix firmware
# 書き込み先の SD カードを確認した場合だけ実行する: mix firmware.burn
```

Nerves の IEx から次を試します。

```elixir
NervesHost.Demo.devices()
NervesHost.Demo.ping(42)
NervesHost.Demo.ping_timed(42)
NervesHost.Demo.ping_many(100, 100)
```

USB デバイスは `apps/nerves_host/config/config.exs` の `:gateway_serial_port` で設定します。
起動ログが通信データに混ざる場合は、[ハードウェア構成](docs/hardware.md) の注意事項を参照してください。

## この実験の対象と制約

- PoC は ESP32-C5 同士の組み合わせに限定。ESP32-S3 向けのビルドや異種チップ間試験は後回しにする

- 通信内容は `PING 42\n` / `PONG 42\n` 形式の単純な ASCII 行（32-bit のシーケンス番号）
- ゲートウェイはアプリケーションコマンドを解釈せず、UART の行単位のデータを中継する
- ESP-NOW の送信受付とノードからの応答は別物。**Raspberry Pi に `PONG` が戻ることを成功条件**とする
- 初期構成はブロードキャスト、ノード 1 台。PSK、暗号化、OTA、RS485、PPP は対象外
- NIF の受信キューは 16 件。満杯時はデータを破棄し、再送処理はまだ実装していない

## ドキュメント

- [ドキュメント一覧](docs/README.md)
- [アーキテクチャ](docs/architecture.md)
- [開発手順](docs/development.md)
- [ハードウェア構成](docs/hardware.md)
- [ロードマップ](docs/roadmap.md)
- [実機検証チェックリスト](docs/verification.md)

## 背景

この構成は、元の `rmenu_link` で使われていた親機・USB ゲートウェイ・子機という仕組みを参考にしています。
ただし、元の非公開リポジトリのソースは取得できていないため、実装を直接移植したものではありません。
AtomVM NIF の登録方法は [最小 NIF の実験](https://qiita.com/mnishiguchi/items/3f067b674e8f45622152) も参考にしています。
