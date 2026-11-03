# 開発・再現手順

実機へ書き込む前に、対象ボードとシリアルポートを確認してください。PoC で使用した MAC とポートは
[ハードウェア構成](hardware.md)に記録しています。

## 必要な環境

- AtomVM アプリとホストテスト：Elixir 1.17 以降、OTP 27 以降
- Nerves firmware：Elixir 1.20 / OTP 29
- AtomVM `release-0.7` のソース（実測時は commit `18b35870`）
- ESP-IDF 5.5 と ESP32-C5 toolchain
- Nerves の開発環境と Raspberry Pi 4

## 1. ホストテスト

```sh
make check
make demo
make test
make test-sender
```

この段階では、NIF のリンクや実際の無線通信は確認しません。

## 2. カスタム AtomVM firmware

最初に AtomVM 側で `elixir_esp32boot` をビルドし、ESP-IDF の環境を有効にします。

```sh
export ATOMVM_REPO="$HOME/atomvm/AtomVM"
. "$HOME/esp/esp-idf/export.sh"
./scripts/build_custom_firmware.sh
```

このスクリプトは `components/esp_now` を AtomVM の ESP32 components へ symlink し、
`build-hello-esp32c5` に firmware を生成します。実機への書き込みは行いません。

同じカスタム firmware を 2 台へ書き込みます。`PORT` は 1 台ずつ確認してください。

```sh
cd "$ATOMVM_REPO/src/platforms/esp32"
idf.py --preview -B build-hello-esp32c5 -p PORT flash
```

標準 firmware を導入する `mix atomvm.esp32.install` は使わないでください。カスタム NIF が上書きされます。

## 3. MAC とチャネルを確認する

使用するボードに合わせ、次の設定を確認します。

- `apps/atomvm_sender/lib/atomvm_sender/config.ex`
- `apps/atomvm_gateway/lib/atomvm_gateway/config.ex`
- `apps/atomvm_node/lib/atomvm_node/config.ex`

PoC では 2.4 GHz のチャネル 6 と、相手の STA MAC を指定したユニキャストを使いました。

## 4. Experiment 1

リポジトリルートから node と sender の `.avm` を書き込みます。

```sh
./scripts/flash_application.sh node /dev/ttyACM0
./scripts/flash_application.sh sender /dev/ttyACM1
```

sender は起動後、1 秒ごとに PING を送ります。両方のシリアルログで、同じ sequence の PING/PONG を確認します。

## 5. Experiment 2

sender ボードへ gateway の `.avm` を書き戻します。ネイティブ firmware の再書き込みは不要です。

```sh
./scripts/flash_application.sh gateway /dev/ttyACM1
```

ホストへ接続したままなら、Nerves を使う前に gateway と node の往復を確認できます。

```sh
elixir scripts/ping_host.exs /dev/ttyACM1 42
elixir scripts/ping_many_host.exs /dev/ttyACM1 100
```

複数回試験では UART を 1 回だけ開き、全 PING で同じ接続を再利用します。ポート番号の入れ替わりを
避けるには、`/dev/serial/by-id/` の MAC を含むパスを指定してください。

確認後、gateway ボードを Raspberry Pi 4 へ接続します。

## 6. Nerves firmware

Nerves 2.0.0-pre.5 は Elixir 1.20 / OTP 29 でビルドします。

```sh
cd apps/nerves_host
MIX_TARGET=rpi4 mix deps.get
MIX_TARGET=rpi4 mix firmware
```

SD カードへ書く場合だけ、書き込み先を確認して `MIX_TARGET=rpi4 mix firmware.burn` を実行します。
既存の Nerves device へ更新する場合は、通常の Nerves firmware update 手順を使います。

gateway のポートは `apps/nerves_host/config/config.exs` の `:gateway_serial_port` で指定します。
Nerves の IEx では次を実行します。

```elixir
NervesHost.Demo.devices()
NervesHost.Demo.ping_timed(42)
NervesHost.Demo.ping_many(100, 100)
```

## 困ったとき

| 症状 | 確認すること |
| --- | --- |
| `:nif_not_loaded` | 標準 firmware ではなく、カスタム NIF 入り firmware か |
| sender が timeout | node の起動、MAC、チャネル 6、両方の U.FL アンテナ |
| node が PING を受けない | 2.4 GHz、peer 登録、送信先 MAC、起動ログ |
| Nerves だけ timeout | gateway のポート名、node の PONG、USB ログの混入。Pi の再起動後は gateway も再起動する |
| `uart:open` が失敗 | `USB_SERIAL_JTAG` の有効化とデバイス名 |
| ESP-IDF build が失敗 | AtomVM checkout、ESP-IDF 5.5、`ATOMVM_REPO`、preview target |

確認済みの条件と結果は [検証結果](verification.md) を参照してください。
