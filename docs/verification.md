# PoC 検証結果

## 使用した環境

| 項目 | 値 |
| --- | --- |
| AtomVM | `release-0.7 / 18b35870` |
| ESP-IDF | `v5.5` |
| Nerves | `2.0.0-pre.5` |
| Nerves system | `nerves_system_rpi4 2.2.1` |
| Nerves ビルド環境 | Elixir 1.20.2 / OTP 29 |
| 無線 | 2.4 GHz、チャネル 6、暗号化なしのユニキャスト |

2 台の XIAO ESP32-C5 には、同じカスタム AtomVM ファームウェアと U.FL 外付けアンテナを使用しました。

## 結果

| 実験 | 成功数 | timeout | RTT（最小 / 平均 / 最大） |
| --- | ---: | ---: | --- |
| Experiment 1：sender ↔ node | 121/121 | 0 | 25 / 33.40 / 47 ms |
| Experiment 2：Nerves ↔ gateway ↔ node | 100/100 | 0 | 29 / 36.18 / 51 ms |
| ホスト連続試験：UART 接続を保持 | 500/500 | 0 | 30 / 39.88 / 54 ms |

次の点も実機で確認しました。

- カスタム NIF の起動、STA MAC 取得、peer 登録
- PING と同じ sequence を持つ PONG の返信
- sender と gateway の `.avm` 切り替え
- Nerves から gateway を `ttyACM0` として認識
- USB ストリームに診断ログが混ざっても、PoC クライアントが無関係な行を無視できること
- U.FL アンテナを付けない状態では送信に失敗し、装着後に通信できたこと

ホストから 500 回送信する比較試験では、PING ごとに UART を開閉する方式は 477/500 でした。
1 つの UART 接続を保持する方式へ変更すると 500/500 になったため、複数回試験では接続を再利用します。
USB 再認識時に `/dev/ttyACM0` と `/dev/ttyACM1` が入れ替わることも確認し、以後は by-id を使用しました。
UART 再利用版を Nerves へ OTA 更新した後も 100/100 で往復しました。Pi の再起動後は gateway が
応答しなかったため、DTR/RTS で gateway を再起動してから試験しました。

## 未検証

- node 停止時とチャネル不一致時の timeout
- USB 抜き差し後の自動復旧
- 暗号化、複数 node、長時間・高頻度通信
- 受信キューが満杯になった場合の統計

実験条件と代表ログは [Experiment 1 実機試験](worklog/20261103-experiment1-hardware-test.md)と
[Nerves を含む初回実機試験](worklog/20261103-first-hardware-test.md)、
[ホスト連続・再接続試験](worklog/20261103-host-reliability-test.md)を参照してください。
