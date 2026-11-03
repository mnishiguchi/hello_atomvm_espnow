# ロードマップ — hello_atomvm_espnow_gateway

## 目標

Raspberry Pi 4（Nerves）→ USB シリアル → XIAO ESP32-C5（AtomVM ゲートウェイ）
→ ESP-NOW → XIAO ESP32-C5（AtomVM ノード）という経路で `PING` を送り、
`PONG` が Nerves に戻ることを確認します。

最初は **XIAO ESP32-C5 を 2 台使う構成に限定**し、無線通信と中継処理の成立を優先します。
ESP32-S3 対応、異種チップ間の組み合わせ、複数ノード対応は PoC の対象外です。
Elixir アプリケーションと NIF の分離は維持し、将来の移植の余地を残します。

## 対象範囲

- **対象**：AtomVM `v0.7.0-beta.0`、XIAO ESP32-C5 × 2、Raspberry Pi 4 / Nerves、ESP-NOW、USB シリアル、PING/PONG、往復時間（RTT）
- **対象外**：ESP32-S3、クロスチップ検証、PPP、音声・画面、OTA、RS485 / Modbus、PSK・暗号化、デバイスの自動探索

## Stage 0 — アプリケーションの土台

- [x] `nerves_host`、`atomvm_gateway`、`atomvm_node` を独立した Mix プロジェクトとして用意
- [x] `PING <seq>\n` / `PONG <seq>\n` の処理と、UART の行バッファを用意
- [x] ゲートウェイの中継処理、ノードの応答処理、Nerves クライアントを用意
- [x] ホスト向けテストとビルド補助スクリプトを用意
- [ ] 開発機で `make check`、`make demo`、`make test` を実行する
- [ ] 3 つの Mix プロジェクトをコンパイルする

**完了条件**：ホスト上のテストに合格し、実行できない API や未実装部分を特定できていること。

## Stage 1 — ESP32-C5 用カスタム AtomVM のビルド

- [x] `HelloEspNow` の Elixir API と、ESP-IDF の NIF 実装案を用意
- [x] Wi-Fi 受信コールバックから FreeRTOS キューへコピーする構成を用意
- [x] カスタムコンポーネントのリンクと ESP32-C5 を既定にしたビルド補助を用意
- [ ] AtomVM `v0.7.0-beta.0` と対応する ESP-IDF で C5 向けにビルドする
- [ ] 同じカスタムファームウェアを 2 台の C5 に書き込む
- [ ] NIF が解決され、MAC 取得・チャネル 6 での起動・送信先登録が成功する

**完了条件**：2 台の C5 で `HelloEspNow` が利用できること。

## Stage 2 — C5 間の ESP-NOW 通信

- [ ] まず PC からゲートウェイの USB シリアルへ `PING 42\n` を送り、ノードへ届くことを確認する
- [ ] ノードが生成した `PONG 42\n` がゲートウェイ経由で PC に戻ることを確認する
- [ ] 100 回の PING/PONG を試し、成功件数と失敗状況を記録する

**完了条件**：C5 → C5 の ESP-NOW 送受信を、USB シリアルからの入出力を含めて確認できること。
ゲートウェイ自身が `PONG` を偽装していないことも確認します。

## Stage 3 — Raspberry Pi 4 / Nerves との接続

- [x] Nerves 側の `Circuits.UART` クライアントと RTT 計測を用意
- [ ] Nerves を Raspberry Pi 4 で起動し、USB 接続した C5 ゲートウェイを認識させる
- [ ] `NervesHost.Demo.ping_timed(42)` の PONG を確認する
- [ ] `NervesHost.Demo.ping_many(100)` の成功率と RTT を記録する
- [ ] USB シリアルのログ混入、タイムアウト、切断時の振る舞いを記録する

**完了条件**：Raspberry Pi 4 → C5 → C5 → C5 → Raspberry Pi 4 の往復が 100 回連続で成功すること。

## Stage 4 — PoC の動作を整理

- [ ] AtomVM と ESP-IDF のバージョン、2 台の C5 のポート、ビルド・書き込みコマンドを確定する
- [ ] ホストとゲートウェイのログから、成功・タイムアウト・想定外フレームを区別できるようにする
- [ ] 最初の動作確認結果を `docs/worklog/` に記録する
- [ ] 既知の制約を `docs/verification.md` と設計文書に反映する

**完了条件**：別の日に同じ 3 台構成で再現できる手順と、観測結果が残っていること。

## Stage 5 — 必要な場合だけ信頼性を確認

- [ ] ノードの電源再投入、USB 抜き差し、チャネル不一致を試す
- [ ] 受信キューあふれやエラーが問題になった場合に計測・復旧機構を追加する
- [ ] 必要ならブロードキャストからユニキャストへ切り替えて比較する
- [ ] 連続送信や長時間待機は、PoC の成果を見て範囲を決める

**完了条件**：次の開発へ進むうえで必要な失敗モードを把握できていること。

## Stage 6 — papa_link_lite への展開（後日）

- [ ] ESP-NOW API と USB 中継処理の再利用範囲を整理する
- [ ] PPP、暗号化、OTA、複数ノード対応などは別プロジェクトで設計する
- [ ] 必要になった時点で ESP32-S3 への移植と S3 / C5 間の互換性を検証する

## 現時点の制約

- 元の非公開 `kurokouji/rmenu_link` のソースをこの環境では参照できていません。現在のコードは直接移植ではありません。
- NIF、USB シリアル、実機の ESP-NOW 通信はいずれも未検証です。チェック済み項目は「コードを用意した」ことを示し、実機成功を意味しません。
- 初回 PoC は固定チャネル 6、ブロードキャスト、ノード 1 台とします。暗号化しないため、秘密情報は送らないでください。

## 次に行うこと

1. 開発機で `make check`、`make demo`、`make test` を実行する。
2. `./scripts/build_custom_firmware.sh` で ESP32-C5 用のカスタム AtomVM をビルドする。
3. 2 台の C5 に同じファームウェアを書き込み、役割ごとの `.avm` を書き込む。
4. PC の USB シリアルから PING/PONG を確認したあと、Raspberry Pi 4 の Nerves に切り替える。
5. 実測した結果を [作業記録](worklog/README.md) に残す。
