# ロードマップ

## 現在地

`hello_atomvm_espnow` の最小 PoC は 2026-11-03 に完了しました。

| 段階 | 完了条件 | 結果 |
| --- | --- | --- |
| Experiment 1 | 2 台の C5 だけで 100 回往復する | 121/121 成功 |
| Experiment 2 | Nerves から node まで 100 回往復する | 100/100 成功 |

カスタム NIF、sender、node、USB gateway、Nerves 2 クライアントが同じ wire protocol で動くことを確認済みです。
GitHub リポジトリ名も `hello_atomvm_espnow` へ変更済みです。

## 次に取り組むなら

PoC の目的は達成しているため、以下は必要になった項目から着手します。

### 信頼性

- [ ] node 停止時とチャネル不一致時の timeout を記録する
- [x] ホストと Nerves で USB 再認識後のポート変更と復旧条件を確認する
- [x] UART 接続を保持して 500 回連続送信する
- [ ] 数時間の連続試験と高頻度試験を行う
- [ ] 必要に応じてアプリ層の再送と受信キューの統計を追加する

### 製品化に向けた整理

- [ ] gateway のデータと ESP-IDF 診断ログを別経路に分ける
- [ ] 8 MB flash に合わせて partition と image 設定を見直す
- [ ] 暗号化、鍵管理、複数 node、OTA を設計する
- [ ] 再利用しやすい API とモジュールの境界を整理する

### 対応機種

- [ ] ESP32-S3 を含む異種チップ間通信を確認する
- [ ] Nerves 2 正式版の公開後に依存関係を更新する

実測値は [検証結果](verification.md)、詳しい経緯は [worklog](worklog/) を参照してください。
