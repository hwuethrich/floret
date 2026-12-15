defmodule Floret.MixProject do
  use Mix.Project

  def project do
    [
      app: :floret,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      consolidate_protocols: false,
      aliases: aliases(),
      deps: deps()
    ]
  end

  # LocalLiveView selects its browser dispatcher at compile time.
  def cli, do: [default_target: :wasm]

  def application do
    [
      extra_applications: [:logger],
      mod: {Floret.Application, []}
    ]
  end

  defp deps do
    [
      {:popcorn, "1.0.2"},
      {:local_live_view,
       github: "software-mansion/popcorn",
       sparse: "local-live-view",
       ref: "0e6a55d1fe38599f6769dc672cbf6a963450da81",
       depth: 1},
      {:esbuild, "~> 0.10", runtime: false},
      {:tailwind, "~> 0.5", runtime: false},
      {:tabler_icons,
       github: "tabler/tabler-icons",
       ref: "c703485ba549bed90bbaae32d87b74f794f97f9f",
       sparse: "/icons",
       app: false,
       compile: false,
       depth: 1},
      {:styler, "~> 1.12", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", "assets.setup", "assets.build"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": ["compile", "floret.assets"],
      "assets.deploy": ["floret.assets --minify"],
      # popcorn.dev runs popcorn.cook on startup and on each rebuild.
      "popcorn.cook": ["floret.build"]
    ]
  end
end
