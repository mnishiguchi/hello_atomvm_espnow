defmodule AtomvmGateway.MixProject do
  use Mix.Project

  def project do
    [
      app: :atomvm_gateway,
      version: "0.1.0",
      elixir: "~> 1.17",
      elixirc_paths: [
        "lib",
        Path.expand("../../components/wire_protocol", __DIR__),
        Path.expand("../../components/esp_now/elixir", __DIR__)
      ],
      start_permanent: Mix.env() == :prod,
      atomvm: [start: AtomvmGateway],
      deps: deps()
    ]
  end

  def application do
    [extra_applications: []]
  end

  defp deps do
    [
      {:exatomvm, git: "https://github.com/atomvm/exatomvm", ref: "14c293b", runtime: false},
      {:atomvm, "== 0.7.0-beta.0", runtime: false},
      {:pythonx, "~> 0.4.0", runtime: false},
      {:req, "~> 0.7.0", runtime: false}
    ]
  end
end
