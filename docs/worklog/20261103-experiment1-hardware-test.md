# 2026-11-03 Experiment 1 実機試験

## 目的

2 台の XIAO ESP32-C5 だけで、AtomVM アプリが ESP-NOW の PING/PONG を自律的に繰り返せることを確認する。
PC は給電、アプリ書き込み、ログ採取だけに使用し、PING の要求元にはしない。

## 使用環境・機材

- sender：XIAO ESP32-C5、STA MAC `38:44:BE:A5:04:DC`、`/dev/ttyACM1`
- node：XIAO ESP32-C5、STA MAC `10:BD:A3:CC:09:60`、`/dev/ttyACM0`
- AtomVM：`release-0.7 / 18b35870`
- ESP-IDF：`v5.5`
- ESP-NOW：2.4 GHz、チャネル 6、暗号化なしのユニキャスト
- 両ボードに U.FL 外付けアンテナを装着

## 実施手順

1. Raspberry Pi 4 へ接続していた gateway ボードを開発ホストへ移した。
2. USB シリアル番号から gateway ボードが `/dev/ttyACM1` であることを確認した。
3. 共通ネイティブファームウェアは維持し、`atomvm_sender.avm` だけを書き込んだ。
4. sender と node のシリアルログで、同じ sequence の PING/PONG を確認した。
5. sender ログを約 2 分間採取し、PING、PONG、timeout、送信結果を集計した。
6. 試験後に `atomvm_gateway.avm` を書き戻し、ホストから 1 回往復して復旧を確認した。

## 結果

- sequence 84〜204 の PING 121 回に対し、PONG も 121 回受信した。
- timeout、unexpected packet、ESP-NOW の `status=fail` はいずれも 0 件だった。
- シリアルログのタイムスタンプから求めた RTT は最小 25 ms、平均 33.40 ms、最大 47 ms だった。
- node 側でも PING 受信と sender MAC 宛ての送信成功を確認した。
- gateway 書き戻し後の `PING 205` は `{:ok, 205, 67}` を返した。

代表ログ：

```text
{sender,ping,100}
I (...) hello_esp_now: send 10:bd:a3:cc:09:60 status=success
{sender,pong,100,<<16,189,163,204,9,96>>}

{node,ping,<<"PING 22">>}
I (...) hello_esp_now: send 38:44:be:a5:04:dc status=success
```

## 判定

PC や Nerves から PING を入力せず、2 台の C5 だけで 100 回以上連続して往復できたため、
Experiment 1 の完了条件を満たした。

## 今後の候補

- timeout、チャネル不一致、USB 抜き差しなどの異常系は別試験として継続する。

## 関連資料

- [ロードマップ](../roadmap.md)
- [検証結果](../verification.md)
- [ADR 0003](../adr/0003-reorganize-experiments.md)
