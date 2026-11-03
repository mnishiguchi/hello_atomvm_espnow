defmodule NervesHost.MixProject do
  use Mix.Project

  @app :nerves_host
  @all_targets [:rpi4]

  def project do
    [
      app: @app,
      version: "0.1.0",
      elixir: "~> 1.19",
      archives: [nerves_bootstrap: "~> 1.17"],
      elixirc_paths: ["lib", Path.expand("../../components/wire_protocol", __DIR__)],
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      releases: [{@app, release()}]
    ]
  end

  def application do
    [
      mod: {NervesHost.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [preferred_targets: [run: :host, test: :host]]
  end

  defp deps do
    [
      {:nerves, "== 2.0.0-pre.5", runtime: false},
      {:nerves_pack, "~> 0.7.2", targets: @all_targets},
      {:nerves_system_rpi4, "~> 2.2", runtime: false, targets: :rpi4},
      {:circuits_uart, "~> 1.7"}
    ]
  end

  defp release do
    [
      overwrite: true,
      cookie: "#{@app}_cookie",
      include_erts: &Nerves.Release.erts/0,
      steps: [&Nerves.init_release/1, :assemble],
      strip_beams: Mix.env() == :prod or [keep: ["Docs"]]
    ]
  end
end
