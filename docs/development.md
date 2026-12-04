# 開発・再現手順

実機へ書き込む前に、対象ボードとシリアルポートを確認してください。PoC で使用した MAC とポートは
[ハードウェア構成](hardware.md)に記録しています。

## 必要な環境

- AtomVM アプリとホストテスト：Elixir 1.17 以降、OTP 27 以降
- コマンド実行：[just](https://github.com/casey/just)
- Nerves firmware：Elixir 1.20 / OTP 29
- AtomVM `release-0.7` の公式 ESP-NOW 追加 commit `dd3d0ea930a25462e34b730a0ec7cc9b16092391`（0.7.0-beta.1 開発版）
- ESP-IDF 5.5 と ESP32-C5 toolchain
- Nerves の開発環境と Raspberry Pi 4

## 1. ホストテスト

リポジトリのルートで実行してください。`just` でコマンド一覧を表示できます。

```sh
just check
just demo
just test
just test-sender
```

デモでは `PONG 42` が返り、最後に `Result: OK` と表示されます。この段階では、公式ドライバや実際の無線通信は確認しません。

## 2. 公式 ESP-NOW 対応 AtomVM firmware

公開済み v0.7.0-beta.0 には公式 ESP-NOW がありません。新しい checkout を用意し、公式 API が追加された commit に固定します。

```sh
export ATOMVM_REPO="$HOME/atomvm/AtomVM-espnow"
git clone --recursive --branch release-0.7 https://github.com/atomvm/AtomVM.git "$ATOMVM_REPO"
git -C "$ATOMVM_REPO" checkout dd3d0ea930a25462e34b730a0ec7cc9b16092391
git -C "$ATOMVM_REPO" submodule update --init --recursive
cmake -S "$ATOMVM_REPO" -B "$ATOMVM_REPO/build"
cmake --build "$ATOMVM_REPO/build" --target elixir_esp32boot
. "$HOME/esp/esp-idf/export.sh"
just build-firmware
```

このスクリプトは `firmware/sdkconfig.espnow` を追加設定として渡し、公式ドライバを有効にして `build-espnow-esp32c5` に firmware を生成します。既存の sdkconfig で公式 ESP-NOW が無効の場合は失敗として報告します。実機への書き込みは行いません。

同じ公式 ESP-NOW 対応 firmware を 2 台へ書き込みます。`PORT` は 1 台ずつ確認してください。

```sh
(cd "$ATOMVM_REPO/src/platforms/esp32" && idf.py --preview -B build-espnow-esp32c5 -p PORT flash)
```

`mix atomvm.esp32.install` は使わないでください。現時点で公開済み beta.0 の firmware には公式 ESP-NOW がありません。

各アプリの Hex `atomvm` 依存は既存の beta.0 を維持しています。これは ExAtomVM の pack/flash 用メタデータであり、実際に起動する firmware と `boot.avm` は上記の checkout からビルドします。公開版更新時に依存も揃えます。pack 時に beta.0 に `espnow` がない旨の警告が出ますが、この組み合わせで C5 の pack/flash と起動を確認しました。初回の Pythonx 環境作成は並列に実行せず、1 アプリずつ書き込んでください。

## 3. MAC とチャネルを確認する

使用するボードに合わせ、次の設定を確認します。

- `apps/atomvm_sender/lib/atomvm_sender/config.ex`
- `apps/atomvm_gateway/lib/atomvm_gateway/config.ex`
- `apps/atomvm_node/lib/atomvm_node/config.ex`

PoC では 2.4 GHz のチャネル 6 と、相手の STA MAC を指定したユニキャストを使いました。

## 4. Experiment 1

リポジトリのルートから node と sender の `.avm` を書き込みます。以下のポートは例です。`ls -l /dev/serial/by-id/` または `tio --list` で、ボードのシリアル番号とポートの対応を確認してから実行します。

```sh
just flash-app node /dev/ttyACM0
just flash-app sender /dev/ttyACM1
```

sender は起動後、1 秒ごとに PING を送ります。両方のシリアルログで、同じ sequence の PING/PONG を確認します。

## 5. Experiment 2

sender ボードへ gateway の `.avm` を書き戻します。ネイティブ firmware の再書き込みは不要です。

```sh
just flash-app gateway /dev/ttyACM1
```

ホストへ接続したままなら、Nerves を使う前に gateway と node の往復を確認できます。

```sh
just ping-host /dev/ttyACM1 42
just ping-many-host /dev/ttyACM1 100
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

`NervesHost.Demo.ping_many(100, 100, 1)` では、timeout した PING を同じ sequence で最大 1 回再送します。開発ホストでは `just ping-many-host PORT 100 1` で試せます。再送の既定値は 0、上限は 3 回です。PING は状態を変えないため、node は同じ sequence に再び PONG を返せます。

集計の `first_attempt_received` は初回成功数、`received` は最終成功数、`retransmissions` は再送した回数です。RTT は成功した試行について集計し、`avg_elapsed_ms` は成功した要求について、再送前の待ち時間を含めて集計します。

欠落を調べるときは gateway の `config.ex` で `@trace_requests` を `true` にしてアプリを書き込み、`:serial_frame` と `:radio_send_result` を sequence で照合します。ログは通信と同じ USB ストリームに出るため、通常の測定では既定の `false` を使います。

## 困ったとき

| 症状 | 確認すること |
| --- | --- |
| `:undef` / `:espnow.open` 失敗 | 公式 API を含む boot.avm、対応 firmware、`CONFIG_AVM_ENABLE_ESPNOW=y` を確認 |
| sender が timeout / send_error | node の起動、MAC、チャネル 6、両方の U.FL アンテナ |
| node が PING を受けない | 2.4 GHz、peer 登録、送信先 MAC、起動ログ |
| Nerves だけ timeout | gateway のポート名、node の PONG、USB ログの混入。Pi の再起動後は gateway も再起動する |
| `uart:open` が失敗 | `USB_SERIAL_JTAG` の有効化とデバイス名 |
| ESP-IDF build が失敗 | AtomVM checkout、ESP-IDF 5.5、`ATOMVM_REPO`、preview target |

実測と残る検証項目は [検証結果](verification.md) を参照してください。
