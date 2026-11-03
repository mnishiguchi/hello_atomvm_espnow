# hello_atomvm_espnow

XIAO ESP32-C5 上の AtomVM から ESP-NOW を使い、Nerves まで含めた最小 PING/PONG を検証した PoC です。
2026-11-03 に、次の 2 つの実験を完了しました。

| 実験 | 経路 | 結果 |
| --- | --- | --- |
| Experiment 1 | ESP32-C5 sender ↔ ESP32-C5 node | 121/121 成功、RTT 25〜47 ms |
| Experiment 2 | Nerves ↔ USB gateway ↔ ESP32-C5 node | 100/100 成功、RTT 29〜52 ms |

追加のホスト試験では、USB UART を開いたまま 500 回送信し、500/500 の往復に成功しました。

当面の対象は XIAO ESP32-C5、AtomVM v0.7、ESP-IDF 5.5、Nerves 2.0.0-pre.5 です。

## 仕組み

Experiment 1 は、2 台の ESP32-C5 だけで無線往復を確認します。

```text
XIAO sender  -- ESP-NOW / PING -->  XIAO node
XIAO sender  <-- ESP-NOW / PONG --  XIAO node
```

Experiment 2 は、同じ sender ボードを USB gateway に切り替え、Nerves から往復します。

```text
Raspberry Pi 4       XIAO gateway             XIAO node
    Nerves      <-- USB serial -->  AtomVM  <-- ESP-NOW -->  AtomVM
```

sender と gateway は同じ物理ボードを使い、書き込む `.avm` だけを切り替えます。node とカスタム NIF は両実験で共通です。

## 実機写真

![Raspberry Pi 4 と 2 台の XIAO ESP32-C5 による ESP-NOW ゲートウェイ実験](docs/assets/atomvm-espnow-gateway-experiment.jpg)

*Experiment 2 の実機構成。左が Raspberry Pi 4、右上が USB 接続の gateway、右下が ESP-NOW node です。*

## リポジトリ構成

| パス | 役割 |
| --- | --- |
| `apps/atomvm_sender/` | 1 秒ごとに PING を送り、PONG または timeout を表示する |
| `apps/atomvm_node/` | PING を検証し、同じ sequence の PONG を返す |
| `apps/atomvm_gateway/` | USB シリアルと ESP-NOW を行単位で中継する |
| `apps/nerves_host/` | gateway を操作し、成功数と RTT を計測する Nerves アプリ |
| `components/esp_now/` | ESP-IDF 用カスタム NIF と Elixir API |
| `components/wire_protocol/` | `PING <seq>\n` / `PONG <seq>\n` の共通処理 |
| `scripts/` | ビルド、書き込み、ホスト試験の補助 |
| `docs/` | 再現手順、設計判断、実測記録 |

4 つのアプリは独立した Mix プロジェクトです。Nerves と AtomVM でツールチェーンが異なるため、Umbrella にはしていません。

## ホストで確認する

Elixir を利用できる環境で、実機を使わないテストを実行できます。

```sh
make check
make demo
make test
make test-sender
```

ESP-NOW NIF や実際の無線通信は、このテストの対象外です。

## 実機で再現する

必要な機材、MAC アドレス、アンテナの注意点は [ハードウェア構成](docs/hardware.md)、
ファームウェアのビルドと書き込みは [開発手順](docs/development.md) を参照してください。

PoC で使用したアプリの切り替えは次のとおりです。ポート名は接続環境に合わせて変更します。

```sh
# Experiment 1
./scripts/flash_application.sh node /dev/ttyACM0
./scripts/flash_application.sh sender /dev/ttyACM1

# Experiment 2へ戻す
./scripts/flash_application.sh gateway /dev/ttyACM1
```

Nerves の IEx では次の関数で確認できます。

```elixir
NervesHost.Demo.devices()
NervesHost.Demo.ping_timed(42)
NervesHost.Demo.ping_many(100, 100)
```

## PoC の範囲

- 2.4 GHz、チャネル 6、暗号化なしのユニキャスト
- node は 1 台、アプリ層の再送なし
- 通信内容は単純な ASCII 行
- ESP32-S3、暗号化、複数 node、OTA は未検証
- gateway のデータと ESP-IDF の診断ログは同じ USB ストリームを使用

今後の候補は [ロードマップ](docs/roadmap.md)、実測値は [検証結果](docs/verification.md) にまとめています。

文書の入口は [docs/README.md](docs/README.md) です。
