# ESP-NOW ネイティブアダプター（実験段階）

ESP-IDF 5.x の ESP-NOW API を、AtomVM からカスタム NIF 経由で利用するためのコンポーネントです。
`esp_now_nif.c` は **実装案**であり、優先対象の ESP32-C5 でもビルドと実機動作はまだ確認できていません。

## 公開する API

Elixir 側：`HelloEspNow.start(channel)`、`add_peer(mac)`、`send(mac, bytes)`、`recv()`、`mac()`。

ネイティブ NIF：`HelloEspNow.Native.start/1`、`add_peer/1`、`send/2`、`recv/0`、`mac/0`。

- `channel`：2.4 GHz の Wi-Fi チャネル（1〜11）。初期値は 6。
- `mac`：6 バイトのバイナリ。デモではブロードキャスト用の `<<255, 255, 255, 255, 255, 255>>` を使用する。
- `recv/0`：`:none` または `{:ok, source_mac, payload}` を返す。一度に取り出すのは最大 1 パケット。
- `send/2`：ESP-IDF が送信要求を受け付けた場合は `:ok` を返す。相手側での受信成功を意味しない。
- エラー：`{:error, esp_err_code}`。NIF を組み込んでいない環境では `{:error, :nif_not_loaded}` を返す想定。

Wi-Fi の受信コールバックでは、受信データを固定長の FreeRTOS キューへコピーするだけにしています。
**コールバック内で AtomVM の term を生成しません。**
キューが満杯の場合はパケットを破棄します。破棄件数の計測はロードマップの Stage 5 で追加する予定です。

## コンポーネントの配置とビルド

```sh
# AtomVM は v0.7.0-beta.0 をチェックアウトしておく
export ATOMVM_REPO="$HOME/atomvm/AtomVM"
# 事前に ESP-IDF の export.sh を読み込んでおく
./scripts/link_component.sh
./scripts/build_custom_firmware.sh  # ESP32-C5 をビルド
```

これらの補助スクリプトは自動で書き込みを行いません。
実機の機種とポートを確認してから、AtomVM ソース内の `src/platforms/esp32` で
`idf.py -B build-hello-esp32c5 -p PORT flash` を実行してください。

カスタムファームウェアは `mix atomvm.esp32.install` で導入する**標準ファームウェアとは異なります**。
まずカスタムファームウェアを導入し、続けてゲートウェイとノードの `.avm` を書き込みます。

## 実機で確認する項目

1. AtomVM `v0.7.0-beta.0` に `REGISTER_NIF_COLLECTION` が正しく登録されること。
2. 使用する ESP-IDF の `esp_now_recv_cb_t` が `esp_now_recv_info_t` を受け取る定義であること。
3. AtomVM と NIF の Wi-Fi 初期化が競合しないこと（このデモでは無線の初期化を先に行う想定）。
4. 対象チップとビルド設定で `USB_SERIAL_JTAG` が利用できること。
5. ESP-IDF / AtomVM の診断ログが USB シリアルのデータに混入しないか、混入した場合に通信がどう影響を受けるか。
6. `nvs_flash_init` の重複初期化や NVS パーティション構成が問題にならないこと。

初期デモでは ESP-NOW の暗号化を使用しません。秘密情報は送らないでください。

## 参考資料

- [AtomVM NIF の最小実装例](https://qiita.com/mnishiguchi/items/3f067b674e8f45622152)
- [ESP-IDF ESP-NOW API（ESP32-C5）](https://docs.espressif.com/projects/esp-idf/en/v5.5.1/esp32c5/api-reference/network/esp_now.html)
