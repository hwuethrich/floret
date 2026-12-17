defmodule Floret.MixProject do
  use Mix.Project

  alias FloretWeb.Playground.DocExamples

  def project do
    [
      app: :floret,
      name: "Floret",
      docs: &docs/0,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      consolidate_protocols: false,
      aliases: aliases(),
      deps: deps()
    ]
  end

  # LocalLiveView selects its browser dispatcher at compile time.
  def cli, do: [default_target: :wasm, preferred_envs: [docs: :docs, lint: :test]]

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
      {:ex_doc, "~> 0.40.5", only: :docs, runtime: false},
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
      docs: ["esbuild docs", "docs"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": ["compile", "floret.assets"],
      "assets.deploy": ["floret.assets --minify"],
      # Serve directory indexes for direct visits to /playground and /doc/.
      "popcorn.dev": ["floret.dev"],
      "popcorn.cook": ["floret.build"],
      # Runs in the test environment, so CI and `mix test` share one build.
      lint: [
        "hex.audit",
        "deps.unlock --check-unused",
        "format --check-formatted",
        "compile --all-warnings --warnings-as-errors"
      ]
    ]
  end

  defp docs do
    Code.require_file("docs/markdown.exs", __DIR__)

    [
      main: "Floret",
      output: "public/doc",
      formatters: ["html"],
      extras: DocExamples.guides(),
      extra_section: "Guides",
      groups_for_extras: [Learn: ~r|^docs/learn/|],
      filter_modules: fn module, _ -> module in DocExamples.modules() end,
      logo: "assets/images/mark.svg",
      favicon: "assets/images/mark.svg",
      markdown_processor: Floret.Docs.Markdown,
      # ExDoc already loads docs_config.js with defer on every HTML page.
      assets: %{"_build/floret_docs/site" => ".", "assets/audio" => "assets"},
      before_closing_head_tag: fn :html -> ~s(<link rel="stylesheet" href="docs_config.css">) end
    ]
  end
end
