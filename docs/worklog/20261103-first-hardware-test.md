# 2026-11-03 Nerves を含む初回実機試験

## 目的

2 台の XIAO ESP32-C5 で ESP-NOW の PING/PONG を確認し、さらに Raspberry Pi 4 の Nerves から
USB gateway を経由して同じ node まで往復する。

## 環境

| 項目 | 値 |
| --- | --- |
| AtomVM | `release-0.7 / 18b35870` |
| ESP-IDF | `v5.5` |
| node | `10:BD:A3:CC:09:60` |
| gateway | `38:44:BE:A5:04:DC` |
| Nerves | `2.0.0-pre.5`、`nerves_system_rpi4 2.2.1` |
| Nerves build | Elixir 1.20.2 / OTP 29 |
| Raspberry Pi 4 | Ethernet `192.168.10.112` |

## 実施内容

1. AtomVM へ `hello_esp_now` NIF を組み込み、ESP32-C5 firmware をビルドした。
2. 2 台へ同じネイティブ firmware と、node / gateway 用の `.avm` を書き込んだ。
3. 2.4 GHz、チャネル 6、相互の STA MAC を指定したユニキャストで往復した。
4. Nerves 2 firmware を Raspberry Pi 4 へ OTA 更新し、gateway を USB 接続した。
5. ホストと Nerves からそれぞれ 100 回試験した。

## 結果

| 要求元 | 成功数 | RTT（最小 / 平均 / 最大） |
| --- | ---: | --- |
| 開発ホスト | 98/100 | 30 / 38.13 / 62 ms |
| Nerves | 100/100 | 29 / 36.0 / 52 ms |

- NIF 起動、STA MAC 取得、peer 登録、PING/PONG の双方向通信に成功した。
- Nerves は gateway を `ttyACM0`、シリアル番号 `38:44:BE:A5:04:DC` として認識した。
- `NervesHost.Demo.ping_timed(42)` は `{:ok, 42, 67}` を返した。
- ホスト試験の 2 timeout は、再送なしのパケット損失か USB の開閉方法かを切り分けていない。

## 最初に通信できなかった原因

両方の XIAO ESP32-C5 に U.FL アンテナを付けていませんでした。アンテナ装着後、MAC 層の送信完了と
PING/PONG の往復が成功しました。XIAO ESP32-C5 では、無線試験前のアンテナ確認が必須です。

代表ログ：

```text
{node,ping,<<"PING 49">>}
I (...) hello_esp_now: send 38:44:be:a5:04:dc status=success
{gateway,radio_rx,<<"PONG 49\n">>}
PONG 49
```

## 判定

Nerves から 100 回連続で往復できたため、Experiment 2 の完了条件を満たしました。

## 関連資料

- [検証結果](../verification.md)
- [Nerves 2 採用 ADR](../adr/0002-use-nerves-2-prerelease.md)
- [Experiment 1 実機試験](20261103-experiment1-hardware-test.md)
