# 2026-11-03 実験構成の再編

## 目的

ESP-NOW 単体と Nerves を含む中継経路を別々に確認できるよう、実験を 2 段階に分ける。

## 変更内容

- 自律的に PING を送る `apps/atomvm_sender` を追加した
- Experiment 1 を sender ↔ node、Experiment 2 を Nerves ↔ gateway ↔ node とした
- node、ESP-NOW NIF、wire protocol を両実験で共用した
- 同じ C5 を `.avm` の書き換えで sender / gateway に切り替えた
- リポジトリ名を `hello_atomvm_espnow` へ変更した

## 結果

- sender のホストテスト 3 件と `.avm` 生成に成功した
- Experiment 1 は 121/121、Experiment 2 は 100/100 の往復に成功した
- Experiment 1 後に gateway アプリを書き戻し、`PING 205` の往復に成功した

## 関連資料

- [ADR 0003](../adr/0003-reorganize-experiments.md)
- [検証結果](../verification.md)
- [Experiment 1 実機試験](20261103-experiment1-hardware-test.md)
- [Nerves を含む初回実機試験](20261103-first-hardware-test.md)
