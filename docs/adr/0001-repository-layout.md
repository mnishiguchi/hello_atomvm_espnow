# ADR 0001: ターゲットごとの独立した Mix プロジェクトを 1 つのリポジトリに置く

- **状態**：採用（ADR 0003 で拡張）
- **日付**：2026-11-03

## 背景

Raspberry Pi 4 向けの Nerves と ESP32 向けの AtomVM では、依存関係やファームウェアのビルド方法が大きく異なります。
一方、USB シリアルと ESP-NOW を用いた一連の通信実験は、同じリポジトリで管理したいと考えました。

## 決定

`apps/atomvm_sender`、`apps/atomvm_node`、`apps/atomvm_gateway`、`apps/nerves_host` を、それぞれ独立した Mix プロジェクトとします。
Umbrella プロジェクトにはしません。

共通の軽量な Elixir プロトコル処理は `components/wire_protocol` に集約し、各 `mix.exs` の `elixirc_paths` から参照します。
当初は ESP-NOW のネイティブアダプターを `components/esp_now` に配置していました。この部分は [ADR 0004](0004-use-official-espnow.md) で変更しました。

## 影響

- 各ターゲットで異なる依存関係とビルド設定を維持できます。
- プロトコルと中継処理の一部は、実機がなくてもホスト上で検証できます。
- ネイティブコンポーネントは、チップごとにファームウェアへ組み込んでビルドする必要があります。
- 共有コードが大きくなった場合は、独立した Mix パッケージへの切り出しを再検討します。

## 関連資料

- [アーキテクチャ](../architecture.md)
- [ロードマップ](../roadmap.md)
- [ADR 0003: ESP-NOW 実験を 2 段階へ再編する](0003-reorganize-experiments.md)
