defmodule Floret.MixProject do
  use Mix.Project

  alias FloretWeb.Playground.DocExamples

  def project do
    [
      app: :floret,
      name: "Floret",
      docs: &docs/0,
      version: "0.3.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      consolidate_protocols: false,
      elixirc_paths: elixirc_paths(Mix.env()),
      aliases: aliases(),
      deps: deps(),
      usage_rules: usage_rules(),
      dialyzer: dialyzer()
    ]
  end

  # LocalLiveView selects its browser dispatcher at compile time.
  # usage_rules reads the test-only browser test dependencies.
  def cli,
    do: [default_target: :wasm, preferred_envs: [docs: :docs, lint: :test, dialyzer: :test, "usage_rules.sync": :test]]

  def application do
    [
      extra_applications: [:logger],
      mod: {Floret.Application, []}
    ]
  end

  # CI caches _build, so the PLTs live there too. Add the apps Floret
  # calls without listing them as runtime dependencies.
  defp dialyzer do
    [
      plt_core_path: "_build/plts",
      plt_local_path: "_build/plts",
      plt_add_apps: [:ex_unit, :mix, :inets, :phoenix_live_view, :file_system, :playwright]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_env), do: ["lib"]

  defp deps do
    [
      {:popcorn, "1.0.2"},
      # LocalLiveView brings Phoenix. Floret's components use it directly.
      {:phoenix, "~> 1.8"},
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
      {:styler, "~> 1.12", only: [:dev, :test], runtime: false},
      # Test-only dependencies stay out of the Popcorn bundle, which packages every compiled app.
      {:phoenix_test_playwright, "~> 0.20.0-rc.3", only: :test, runtime: false},
      {:playwright, "~> 1.65", hex: :playwright_ex, only: :test, runtime: false},
      {:bandit, "~> 1.6", only: :test},
      {:usage_rules, "~> 1.3", only: :test, runtime: false},
      {:dialyxir, "~> 1.4", only: :test, runtime: false}
    ]
  end

  # Run `mix usage_rules.sync` after updating these dependencies.
  defp usage_rules do
    [
      skills: [
        location: ".claude/skills",
        build: [
          phoenix: [
            description:
              "Use when writing or changing Phoenix and LiveView code in lib/floret_web/: LocalLiveViews, function components, HEEx templates, hooks, events and patches.",
            # Floret has no database, so skip the Ecto rules.
            usage_rules: [{:phoenix, except: [:ecto]}]
          ],
          playwright: [
            description:
              "Use when writing, running or debugging the browser tests in test/browser/ (PhoenixTest.Playwright.Case, Playwright.Page, Playwright.Locator, mix playwright.install).",
            usage_rules: [:phoenix_test_playwright, :playwright]
          ]
        ]
      ]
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
        "compile --all-warnings --warnings-as-errors",
        "dialyzer"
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
