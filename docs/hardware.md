# ハードウェア構成

## 必要な機材

- Raspberry Pi 4：Experiment 2 の Nerves host
- XIAO ESP32-C5 × 2：sender / gateway 用と node 用
- XIAO ESP32-C5 用 U.FL 外付けアンテナ × 2
- USB ケーブルと給電環境

ブレッドボードと Wi-Fi アクセスポイントは不要です。

> **重要**：XIAO ESP32-C5 は外付けアンテナを使います。PoC では、アンテナ未装着が通信失敗の原因になりました。
> 無線を試す前に、両方のボードへ確実に装着してください。

## 使用したボード

USB ポート名は挿し直すと変わることがあります。物理ボードは STA MAC または USB シリアル番号で識別します。

| 役割 | STA MAC | Experiment 1 でのポート |
| --- | --- | --- |
| sender / gateway | `38:44:BE:A5:04:DC` | `/dev/ttyACM1` |
| node | `10:BD:A3:CC:09:60` | `/dev/ttyACM0` |

`tio --list` または `/dev/serial/by-id/` で、書き込み前に対応を確認してください。

## Experiment 1

2 台とも開発ホストへ接続します。USB は給電、書き込み、ログ採取にだけ使います。

```text
開発ホスト -- USB -- XIAO sender  )) ESP-NOW ((  XIAO node -- USB -- 開発ホスト
```

## Experiment 2

sender に使ったボードへ gateway アプリを書き戻し、Raspberry Pi 4 へ接続します。node は別途給電します。

```text
Raspberry Pi 4 -- USB -- XIAO gateway  )) ESP-NOW ((  XIAO node
```

Nerves では gateway が `/dev/ttyACM0` として認識されました。接続のたびに実際の名前を確認してください。

## 無線設定

- Wi-Fi mode：Station（STA）
- 周波数帯：2.4 GHz
- チャネル：6
- ESP-NOW peer：相手の STA MAC を指定したユニキャスト
- payload：`PING <seq>\n` / `PONG <seq>\n`
- 暗号化：なし。実験用であり、秘密情報は送らない

MAC とチャネルは各アプリの `Config` モジュールにあります。別のボードを使う場合は必ず変更してください。

## USB シリアルの注意点

gateway は `USB_SERIAL_JTAG` をデータ経路として使います。AtomVM と ESP-IDF の診断ログも同じストリームへ
出力されるため、PoC クライアントは PING/PONG 以外の行を無視します。製品化する場合は、診断ログを別 UART
または別 CDC endpoint へ分ける設計が必要です。
