import Config

# EthernetはDHCPで接続する。
config :vintage_net,
  regulatory_domain: "JP",
  config: [
    {"eth0", %{type: VintageNetEthernet, ipv4: %{method: :dhcp}}}
  ]

# SSH から IEx と firmware update を利用するため、開発機の公開鍵を含める。
keys =
  System.user_home!()
  |> Path.join(".ssh/id_{rsa,ecdsa,ed25519}.pub")
  |> Path.wildcard()

if keys == [] do
  Mix.raise("~/.ssh に SSH 公開鍵がありません")
end

config :nerves_ssh, authorized_keys: Enum.map(keys, &File.read!/1)

config :nerves_runtime, startup_guard_enabled: true
