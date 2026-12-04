# ADR 0004: AtomVM 公式 ESP-NOW API を使う

- **状態**：採用
- **日付**：2026-12-02

## 背景

AtomVM の [PR #2472](https://github.com/atomvm/AtomVM/pull/2472) で公式 `espnow` モジュールが追加されました。公開済み beta.0 ではなく beta.1 開発版の commit `dd3d0ea930a25462e34b730a0ec7cc9b16092391` を使用します。

## 決定

- 公式 API をアプリから直接呼び、port と mailbox を使う。`CONFIG_AVM_ENABLE_ESPNOW=y` で公式 firmware をビルドする。
- 既存の 2 つの実験、MAC 設定、wire protocol、Nerves アプリは維持する。
- 受信元 MAC を照合し、sender の待機時間は単調時計で管理する。RSSI をログに追加する。
- Hex の beta.0 依存は pack/flash 用として当面維持し、正式公開後に揃える。

## 影響

公式ドライバは opt-in であり、現時点ではソースからの firmware ビルドが必要です。無線送信結果とアプリ層 PONG は別に判定します。MAC 照合は認証ではありません。実機試験の結果は [検証結果](../verification.md) に記録します。

## 参考

- [AtomVM Network Programming Guide: ESP-NOW](https://doc.atomvm.org/latest/network-programming-guide.html#esp-now-esp32)
- [固定 commit の espnow.erl](https://github.com/atomvm/AtomVM/blob/dd3d0ea930a25462e34b730a0ec7cc9b16092391/libs/avm_esp32/src/espnow.erl)
