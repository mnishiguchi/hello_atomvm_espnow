# ADR 0003: ESP-NOW 実験を 2 段階に分ける

- **状態**：採用
- **日付**：2026-11-03

## 背景

ESP-NOW 自体の問題と、USB シリアル中継や Nerves の問題を一度に調べると、失敗箇所を特定しにくくなります。
無線だけを先に確認できる構成が必要でした。

## 決定

- Experiment 1 は、2 台の XIAO ESP32-C5 による自律 PING/PONG とする
- Experiment 2 は、Nerves ↔ USB gateway ↔ ESP32-C5 node の往復とする
- node、ESP-NOW NIF、wire protocol は両実験で共用する
- 同じ物理ボードを、Experiment 1 では sender、Experiment 2 では gateway として使う
- 4 つのアプリは独立した Mix プロジェクトとして `apps/` に置く
- リポジトリ名を `hello_atomvm_espnow` とする

## 結果

Experiment 1 は 121/121、Experiment 2 は 100/100 の往復に成功しました。sender と gateway は、
共通のネイティブ firmware を維持したまま `.avm` の書き換えだけで切り替えられました。

## 影響

- 無線、USB、Nerves の問題を段階ごとに切り分けられる
- node とネイティブ NIF の実装を両実験で再利用できる
- 実験を切り替えるときは、sender / gateway ボードの `.avm` を書き換える必要がある

## 関連資料

- [ADR 0001：リポジトリ構成](0001-repository-layout.md)
- [アーキテクチャ](../architecture.md)
- [検証結果](../verification.md)
