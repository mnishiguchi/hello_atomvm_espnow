# アーキテクチャ

この PoC は、ESP-NOW 単体と Nerves を含む経路を分けて検証します。2 台の XIAO ESP32-C5、
カスタム NIF、wire protocol、node アプリは両方の実験で共通です。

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
`{:sender, :pong, sequence, sender_mac}`、1 秒以内に届かなければ
`{:sender, :timeout, sequence}` を表示します。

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
| `components/esp_now` | ESP-IDF NIF と `HelloEspNow` API |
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
- Wi-Fi 受信コールバックは固定長キューへコピーするだけにし、AtomVM の term は VM スレッドで生成する
- `HelloEspNow.send/2` の `:ok` は送信要求の受付であり、相手での受信完了ではない
- 成功は、要求元へ同じ sequence の PONG が戻った時点で判定する

## PoC 時点の制約

- 2.4 GHz、チャネル 6、暗号化なしのユニキャスト
- アプリ層の再送、送信完了通知、キューあふれ統計は未実装
- gateway の通信データと ESP-IDF の診断ログは同じ USB ストリームを流れる
- ESP32-S3、複数 node、暗号化は未検証

結果は [検証結果](verification.md)、詳細ログは [worklog](worklog/) を参照してください。
