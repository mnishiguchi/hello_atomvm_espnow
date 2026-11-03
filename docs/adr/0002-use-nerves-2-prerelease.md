# ADR 0002: Nerves 2 pre-release を PoC に使用する

## 状態

採用

## 背景

Raspberry Pi 4 側は新規の小さな PoC であり、既存製品との依存互換性を維持する必要はありません。
2026-11-03 時点で `nerves 2.0.0-pre.5` が公開され、Elixir 1.20 と
`nerves_system_rpi4 2.2.x` を使用できます。一方、Nerves 2 は正式リリース前で、API が変わる可能性があります。

## 決定

- `apps/nerves_host` は `nerves 2.0.0-pre.5` に固定する。
- 開発環境は Elixir 1.20 / OTP 29、`nerves_bootstrap ~> 1.17` とする。
- Raspberry Pi 4 system は `~> 2.2`、`circuits_uart` は `~> 1.7` を使用する。
- SSH 公開鍵を組み込み、Ethernet は DHCP で接続する。
- PoC 達成後、Nerves 2 の正式版へ更新する際にこの ADR と lockfile を見直す。

## 影響

新しい Nerves toolchain を検証できますが、pre-release 固有の不具合が発生した場合は Nerves 1.15 系へ戻す可能性があります。
その場合も AtomVM / ESP-NOW 側の wire protocol は変更しません。

`nerves_system_rpi4 2.2.1` のターゲットは OTP 29 のため、OTP 28 のホストではメジャーバージョン不一致として
ファームウェア生成が拒否されます。また、Nerves 2 では `Nerves.init_release/1` と
再現可能ビルド用の `:source_date_epoch` を設定します。
