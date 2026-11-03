# ESP-NOW ネイティブアダプター

ESP-IDF 5.5 の ESP-NOW API を AtomVM から使うためのカスタム NIF です。
XIAO ESP32-C5 と AtomVM `release-0.7 / 18b35870` でビルドし、実機の双方向通信を確認済みです。

## Elixir API

| 関数 | 戻り値 | 説明 |
| --- | --- | --- |
| `HelloEspNow.start(channel)` | `:ok \| {:error, code}` | STA モードで Wi-Fi と ESP-NOW を開始する |
| `HelloEspNow.add_peer(mac)` | `:ok \| {:error, code}` | 6 バイトの STA MAC を送信先に登録する |
| `HelloEspNow.send(mac, bytes)` | `:ok \| {:error, code}` | 1〜250 バイトの送信要求を受け付ける |
| `HelloEspNow.recv()` | `:none \| {:ok, mac, bytes}` | 受信キューから 1 パケット取り出す |
| `HelloEspNow.mac()` | `{:ok, mac}` | 自身の STA MAC を返す |

`send/2` の `:ok` は送信要求を受け付けたことだけを表し、相手アプリでの受信完了は保証しません。
NIF を含まない AtomVM では `{:error, :nif_not_loaded}` を返します。

## 実装上の注意

Wi-Fi の受信コールバックは、受信データを固定長の FreeRTOS キューへコピーするだけです。
AtomVM の term は VM スレッドで生成します。キューが満杯の場合はパケットを破棄し、現在は破棄件数を計測しません。

PoC の設定は 2.4 GHz、チャネル 6、暗号化なしのユニキャストです。秘密情報の送信には使用しないでください。

## ファームウェアへ組み込む

```sh
export ATOMVM_REPO="$HOME/atomvm/AtomVM"
. "$HOME/esp/esp-idf/export.sh"
./scripts/link_component.sh
./scripts/build_custom_firmware.sh
```

補助スクリプトはビルドだけを行い、実機には書き込みません。対象ボードとポートを確認してから、
AtomVM の `src/platforms/esp32` で次を実行します。

```sh
idf.py -B build-hello-esp32c5 -p PORT flash
```

このカスタムファームウェアは、`mix atomvm.esp32.install` で導入する標準ファームウェアとは異なります。
カスタムファームウェアを書いた後で、各アプリの `.avm` を書き込みます。

詳しい手順は [開発手順](../../docs/development.md)、実測結果は [検証結果](../../docs/verification.md) を参照してください。
