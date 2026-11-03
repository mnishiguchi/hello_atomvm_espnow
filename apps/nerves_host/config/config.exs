import Config

Application.start(:nerves_bootstrap)

config :nerves_host,
  gateway_serial_port: "/dev/ttyACM0"

# Nerves 2 の再現可能ビルドで必須。リポジトリ作成時刻に固定する。
config :nerves, source_date_epoch: "1793704708"

if Mix.target() != :host do
  import_config "target.exs"
end
