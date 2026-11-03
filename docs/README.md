# ドキュメント

PoC は完了しています。初めて読む場合は、目的に合わせて次の文書から参照してください。

## 実装を理解する

- [アーキテクチャ](architecture.md)：2 つの実験とデータの流れ
- [ハードウェア構成](hardware.md)：機材、接続、MAC アドレス、アンテナ
- [開発手順](development.md)：ビルド、書き込み、実行、トラブル対応
- [検証結果](verification.md)：PoC の条件と実測値
- [ロードマップ](roadmap.md)：PoC 完了後の候補

## 判断と経緯を調べる

- [ADR](adr/)：リポジトリ構成、Nerves 2、実験分割の判断
- [worklog](worklog/)：試行錯誤、失敗原因、実機ログ
- [assets](assets/)：写真や図の置き場所

特に実測結果の詳細は、[Experiment 1 実機試験](worklog/20261103-experiment1-hardware-test.md)と
[Nerves を含む初回実機試験](worklog/20261103-first-hardware-test.md)、
[ホスト連続・再接続試験](worklog/20261103-host-reliability-test.md)にあります。

## 文書の使い分け

- `docs/` 直下：現在有効な説明と手順
- `docs/adr/`：後から変わりにくい設計判断
- `docs/worklog/`：その時点の条件と観察結果

本文は日本語を基本とし、API 名、コマンド、パス、コード識別子は元の表記を使います。
