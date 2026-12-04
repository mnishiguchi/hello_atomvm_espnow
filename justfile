set shell := ["sh", "-eu", "-c"]
set positional-arguments

# 利用できるコマンドを表示する。
@default:
    just --list

# リポジトリ構成とソースを確認する。
@check:
    sh scripts/check_layout.sh
    sh scripts/check_source.sh

# 実機を使わず PING/PONG を実演する。
@demo:
    elixir scripts/demo_host.exs

# ホスト上で共通処理を検証する。
@test:
    elixir scripts/test_host.exs

# sender のテストを実行する。
@test-sender:
    cd apps/atomvm_sender && mix test

# 公式 ESP-NOW 対応 firmware をビルドする。
@build-firmware:
    sh scripts/build_firmware.sh

# 指定したボードに sender、gateway、node のいずれかのアプリを書き込む。
@flash-app role port:
    sh scripts/flash_application.sh "$@"

# gateway 経由で PING を 1 回送る。
@ping-host *args:
    elixir scripts/ping_host.exs "$@"

# gateway 経由で PING を繰り返す。
@ping-many-host *args:
    elixir scripts/ping_many_host.exs "$@"
