# 2026-12-02 公式 ESP-NOW API への移行

## 目的

AtomVM の公式 API を使う最小実験を構築する。

## 実施内容

- upstream PR #2472 と `espnow.erl` の公開 API を確認した。
- sender / node / gateway を port と mailbox ベースに変更した。
- peer MAC と PONG sequence を照合し、RSSI を記録する。無関係な受信で PONG の待機期限が伸びないようにした。
- firmware の追加設定とビルド手順を更新した。Nerves と wire protocol は変更していない。
- ホストテストに mailbox の受信形式、他 peer、古い sequence、不正フレーム、timeout を追加した。

## 結果

12 月 2 日時点では `make check` とシェルスクリプトの構文チェックのみを実施した。

12 月 4 日にホストテスト、3 アプリの pack、公式 firmware のビルドと C5 2 台での書き込みを確認した。sender ↔ node の往復、USB gateway 経由の 100/100 回の往復、node 停止時の timeout と再起動後の復旧を確認した。条件と測定値は [検証結果](../verification.md) に記載する。

## 残件

[検証結果](../verification.md) の公式 API 版の項目を順番に確認する。以前の実測値は上書きしない。
