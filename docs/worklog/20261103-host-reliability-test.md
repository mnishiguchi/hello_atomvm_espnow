# 2026-11-03 ホスト連続・再接続試験

## 目的

2 台を開発ホストへ接続した状態で、gateway ↔ node の連続往復と USB 再認識後の復旧条件を確認する。

## USB 再認識

2 台の USB が再認識されたとき、gateway は `/dev/ttyACM1` から `/dev/ttyACM0`、node は
`/dev/ttyACM0` から `/dev/ttyACM1` へ入れ替わった。固定のポート番号を指定すると、node の USB へ
誤って PING を書き込んで timeout した。

以後は、STA MAC を含む次の by-id を使用した。

```text
/dev/serial/by-id/usb-Espressif_USB_JTAG_serial_debug_unit_38:44:BE:A5:04:DC-if00
```

再認識直後は通信が復旧せず、DTR/RTS で gateway と node を再起動した後に PING/PONG が再開した。

## 500 回比較試験

送信間隔は 50 ms、timeout は 2 秒とした。

| UART の扱い | 成功数 | timeout | RTT（最小 / 平均 / 最大） |
| --- | ---: | ---: | --- |
| PING ごとに開閉 | 477/500 | 23 | 30 / 34.81 / 64 ms |
| 1 接続を保持 | 500/500 | 0 | 30 / 39.88 / 54 ms |

timeout は特定区間へ集中せず、sequence 11〜475 の間に散発した。複数回試験では UART を 1 回だけ開き、
全 PING で同じ接続を再利用する実装へ変更した。

## エラー処理

誤った USB デバイスを指定した場合、Circuits.UART process が `:port_timed_out` で終了することがあった。
UART process を呼び出し元から unlink し、open / close の exit をエラーへ変換するよう修正した。
エラー後も正しい gateway を指定した単発 PING は成功した。

## Nerves 再接続

gateway を Raspberry Pi 4 へ戻すと、Nerves は `ttyACM0`、シリアル番号 `38:44:BE:A5:04:DC` として
再認識した。UART を PING ごとに開閉する旧 firmware では 98/100 だった。

UART 再利用版を OTA 更新した後、Pi は正常に Ethernet へ復帰した。ただし gateway 自体は応答しなかったため、
Nerves から DTR/RTS をパルスして再起動した。再起動後の 100 回試験は 100/100、RTT は最小 29 ms、
平均 36.18 ms、最大 51 ms だった。

## 判定

- 複数回試験では UART 接続を保持する
- デバイス指定には `/dev/serial/by-id/` を使う
- USB 再認識後に応答しない場合は、対象ボードを再起動する
- Nerves の OTA 更新で Pi が再起動した後は、gateway の応答も確認する

## 関連資料

- [検証結果](../verification.md)
- [開発・再現手順](../development.md)
- [ロードマップ](../roadmap.md)
