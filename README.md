# hello_atomvm_espnow

XIAO ESP32-C5 上の AtomVM から公式 ESP-NOW API を使い、PING/PONG を試す PoC です。2 台の ESP32 間通信と、開発ホスト・Raspberry Pi 4 の Nerves から USB gateway を経由する通信を確認しました。Pi の連続試験では再送なしで 500/500 回成功し、平均 RTT は 17.35 ms でした。実測値は [検証結果](docs/verification.md) を参照してください。

当面の対象は XIAO ESP32-C5、AtomVM 0.7.0-beta.1 開発版（`dd3d0ea9`）、ESP-IDF 5.5、Nerves 2.0.0-pre.5 です。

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

sender と gateway は同じ物理ボードを使い、書き込む `.avm` だけを切り替えます。node と公式 ESP-NOW 対応 firmware は両実験で共通です。

## 公式 ESP-NOW API

AtomVM の `:espnow` を直接呼び出します。

```elixir
{:ok, radio} = :espnow.open(channel: 6)
:ok = :espnow.add_peer(radio, peer_mac)
:ok = :espnow.send(radio, peer_mac, "PING 1\n")

receive do
  {:espnow, :rx, ^peer_mac, data, %{rssi: rssi}} ->
    :erlang.display({data, rssi})
after
  1_000 -> :timeout
end

:ok = :espnow.close(radio)
```

`peer_mac` には相手の STA MAC（6 バイト）を設定します。公開済みの beta.0 ではなく、[公式 ESP-NOW が追加された commit](https://github.com/atomvm/AtomVM/commit/dd3d0ea930a25462e34b730a0ec7cc9b16092391) を使い、`CONFIG_AVM_ENABLE_ESPNOW=y` でビルドします。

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
| `firmware/sdkconfig.espnow` | AtomVM 公式 ESP-NOW を有効にする設定 |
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

公式ドライバと実際の無線通信はホストテストの対象外です。受信メッセージの形式、peer と sequence の照合はホストで確認できます。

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
