# アーキテクチャ

この PoC は、ESP-NOW 単体と Nerves を含む経路を分けて検証します。2 台の XIAO ESP32-C5、
公式 ESP-NOW ドライバ、wire protocol、node アプリは両方の実験で共通です。

## Experiment 1：ESP-NOW 単体

```text
apps/atomvm_sender                         apps/atomvm_node
+----------------------+                  +----------------------+
| sequenceを自動採番   | -- ESP-NOW -->  | PINGを検証           |
| 1秒ごとにPING送信    | <-- ESP-NOW --  | 同じsequenceでPONG    |
| PONG/timeoutを表示   |                  | 受信ログを表示        |
+----------------------+                  +----------------------+
```

sender は USB からの指示を必要としません。PONG を受け取ると
`{:sender, :pong, sequence, sender_mac, rssi}` を表示します。無線送信成功後に 1 秒以内に PONG が届かなければ `{:sender, :timeout, sequence}`、送信自体が失敗した場合は `:send_error` を表示します。

## Experiment 2：Nerves を含む経路

```text
apps/nerves_host        apps/atomvm_gateway               apps/atomvm_node
+----------------+     +----------------------+          +------------------+
| Raspberry Pi 4 |     | XIAO C5 + AtomVM   |          | XIAO C5 + AtomVM |
| Circuits.UART  |<--->| USB/ESP-NOW中継     |<-------->| PING → PONG      |
| RTT・成功数     | USB | 行バッファ           | ESP-NOW  | 応答処理         |
+----------------+     +----------------------+          +------------------+
```

Nerves が要求元、gateway が USB シリアルと ESP-NOW の変換点、node が応答先です。
gateway は PING/PONG の意味を変えず、完全な 1 行を 1 個の ESP-NOW パケットとして転送します。

## アプリと共通部品

| パス | 責務 |
| --- | --- |
| `firmware/sdkconfig.espnow` | 公式 ESP-NOW ドライバの有効化 |
| `components/wire_protocol` | PING/PONG の encode、decode、行バッファ |
| `apps/atomvm_node` | 両実験に共通する応答処理 |
| `apps/atomvm_sender` | Experiment 1 の要求元 |
| `apps/atomvm_gateway` | Experiment 2 の中継 |
| `apps/nerves_host` | Experiment 2 の要求元と計測 |

sender と gateway は同じ物理ボードを使います。共通のネイティブファームウェアは書き直さず、
役割に応じた `.avm` だけを切り替えます。

## 通信境界

- USB シリアルはバイトストリームなので、`HelloLineBuffer.feed/2` で行を復元する
- ESP-NOW はパケット単位で、1 パケットに PING または PONG を 1 行入れる
- `:espnow.open/1` で開いた port を各アプリが保持し、`:espnow.add_peer/2` と `:espnow.send/3` を直接呼び出す
- 無線受信は `{:espnow, :rx, mac, data, %{rssi: rssi}}` メッセージを `receive` で処理する。gateway の USB 受信は専用プロセスが `:uart.read/1` で待機する。中継プロセスは USB と無線の受信をメッセージとして扱い、処理待ちの USB チャンクは 1 件までに制限する
- 設定済み peer 以外の受信フレームは破棄する。MAC 照合は認証ではなく、無線干渉も防げない
- `:espnow.send/3` の `:ok` はユニキャストの無線レベルの ACK を示す。アプリ層で PING を処理した保証ではない
- sender は単調増加時計で PONG の待機期限を管理する。不正フレームで待機期限を延長しない
- 成功は、要求元へ同じ sequence の PONG が戻った時点で判定する

## PoC 時点の制約

- 2.4 GHz、チャネル 6、暗号化なしのユニキャスト
- ホストの連続試験では timeout 時に回数制限付きの再送を選べる。公式 API の `:espnow.stats/1` でドライバの drop 数を取得できるが、アプリの mailbox は無制限なので高負荷試験が必要
- gateway の通信データと ESP-IDF の診断ログは同じ USB ストリームを流れる
- ESP32-S3、複数 node、暗号化は未検証

結果は [検証結果](verification.md)、詳細ログは [worklog](worklog/) を参照してください。
