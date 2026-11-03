# 開発手順

このページではホスト上の確認からカスタム AtomVM ファームウェア、Nerves の起動までを扱います。
**実機に書き込む前に、必ず接続先ポートと対象ボードを確認してください。**

## 事前準備

- Elixir 1.17 以降、Erlang/OTP 27 以降（Mix プロジェクトのホスト実行用）
- AtomVM `v0.7.0-beta.0` のソースチェックアウト
- ESP32-C5 に対応する ESP-IDF 5.x のツールチェーン
- Nerves の開発環境と Raspberry Pi 4 用システム
- USB ケーブルとノード用の電源

## ホスト上での確認

```sh
make check
make demo
make test
```

これらのコマンドでは、ESP-NOW NIF のコンパイルや実際の無線通信は確認できません。

## カスタム AtomVM ファームウェア

```sh
cd ~/atomvm/AtomVM
git checkout v0.7.0-beta.0
cd -
export ATOMVM_REPO="$HOME/atomvm/AtomVM"
. "$HOME/esp/esp-idf/export.sh"
./scripts/link_component.sh
./scripts/build_custom_firmware.sh  # 既定ターゲット: esp32c5
```

実機への書き込みは自動では行いません。対象チップとポートを確認してから、明示的に実行してください。

```sh
cd "$ATOMVM_REPO/src/platforms/esp32"
idf.py -B build-hello-esp32c5 -p /dev/ttyACM0 flash
# ノードに書き込んだ後、ゲートウェイにも同じ C5 用カスタムファームウェアを書き込む
```

`idf.py -DATOMVM_ELIXIR_SUPPORT=on set-target` 相当の設定はビルド補助スクリプトに含めています。
AtomVM v0.7 の `.avm` は通常、アプリケーション用のフラッシュ領域（一般的には `0x250000`）へ書き込みます。
**カスタム NIF を入れたファームウェアを、標準版の `mix atomvm.esp32.install` で上書きしないでください。**

## AtomVM アプリケーションのビルドと書き込み

まず ESP32-C5 用ファームウェアを 1 種類だけビルドします。両ボードのネイティブ部分は共通で、役割の違いは `.avm` アプリケーションで切り替えます。

```sh
cd apps/atomvm_node
mix deps.get
mix atomvm.packbeam
mix atomvm.esp32.flash --port /dev/ttyACM0

cd ../atomvm_gateway
mix deps.get
mix atomvm.packbeam
mix atomvm.esp32.flash --port /dev/ttyACM1
```

ゲートウェイは `AtomvmGateway.Config`、ノードは `AtomvmNode.Config` でチャネルと送信先を設定します。
初期状態は両方ともチャネル 6、ブロードキャストなので、相手の MAC アドレスを事前に調べる必要はありません。
複数のノードが動作する環境では `PING` に対して `PONG` が複数届く可能性があります。必要に応じてユニキャストへ切り替えてください。

## Nerves のビルドと起動

```sh
cd apps/nerves_host
MIX_TARGET=rpi4 mix deps.get
MIX_TARGET=rpi4 mix firmware
# SD カードの内容が消えるため、書き込み先を確認した場合だけ実行する
# MIX_TARGET=rpi4 mix firmware.burn
```

`apps/nerves_host/config/config.exs` の `:gateway_serial_port` に `/dev/ttyACM0` などを指定します。
Nerves の IEx から `NervesHost.Demo.ping_timed(42)`、`NervesHost.Demo.ping_many(100)` を実行します。

## 問題が発生した場合

| 症状 | 確認する項目 |
| --- | --- |
| `:nif_not_loaded` | 標準版ではなく、カスタム NIF を組み込んだ AtomVM ファームウェアが書き込まれているか |
| `:startup_failed` | ESP-IDF のバージョン、NIF、NVS、UART デバイス。`esp_err_t` の数値も記録する |
| ノードが `PING` を受信しない | 両ボードのチャネル、2.4 GHz、起動状態、ユニキャスト／ブロードキャストの設定 |
| Raspberry Pi 側がタイムアウトする | ノードが `PONG` を返しているか。ESP-NOW の送信受付だけでは成功としない |
| 不正なシリアルフレームを受信する | USB のコンソール出力や診断ログがデータに混入していないか |
| `uart:open` でエラーになる | カスタムファームウェアと対象チップで `USB_SERIAL_JTAG` が使用可能か |
| ESP-IDF のビルドに失敗する | `ATOMVM_REPO` のチェックアウト、ESP-IDF の互換性、ビルドディレクトリの分離 |

確認結果は [実機検証チェックリスト](verification.md) と [作業記録](worklog/README.md) に残してください。
