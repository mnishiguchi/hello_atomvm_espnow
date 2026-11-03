defmodule NervesHost.MixProject do
  use Mix.Project

  @target System.get_env("MIX_TARGET") || "host"
  @all_targets [:rpi4]

  def project do
    [
      app: :nerves_host,
      version: "0.1.0",
      elixir: "~> 1.17",
      archives: [nerves_bootstrap: "~> 1.16"],
      elixirc_paths: ["lib", "../../components/wire_protocol"],
      target: @target,
      build_embedded: @target != "host",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      releases: [{:nerves_host, [overwrite: true]}]
    ]
  end

  def application do
    [
      mod: {NervesHost.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  defp deps do
    [
      {:nerves, "~> 1.12", runtime: false},
      {:nerves_pack, "~> 0.7", targets: @all_targets},
      {:nerves_system_rpi4, "~> 2.2", runtime: false, targets: :rpi4},
      {:circuits_uart, "~> 1.5"}
    ]
  end
end
