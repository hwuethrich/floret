defmodule Floret.MixProject do
  use Mix.Project

  def project do
    [
      app: :floret,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      consolidate_protocols: false,
      aliases: ["assets.build": ["esbuild floret"], "popcorn.cook": &cook/1],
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

  # popcorn.dev uses this same task for its initial build and on every rebuild.
  defp cook(args) do
    # A dev watcher inherits the target it started with, even across changes
    # to this project. Never overwrite a working bundle with the host app.
    if Mix.target() != :wasm do
      Mix.raise("Floret requires MIX_TARGET=wasm. Restart mix popcorn.dev with the default target.")
    end

    Mix.Task.run("popcorn.cook", args)
    {options, _} = OptionParser.parse!(args, strict: [out_dir: :string])
    out = Keyword.get(options, :out_dir, "public/out")
    assets = Path.join(Path.dirname(out), "assets")
    flags = if Mix.env() == :prod, do: ["--minify"], else: []
    Mix.Task.run("assets.build", ["--outdir=#{assets}" | flags])

    index = FloretWeb.Playground.FunctionIndex.build()

    File.write!(Path.join(out, "functions.js"), [
      "export default ",
      JSON.encode_to_iodata!(index),
      ";\n"
    ])

    copy_licenses(Path.join(out, "licenses"))
  end

  defp copy_licenses(licenses) do
    File.mkdir_p!(licenses)
    File.cp!("assets/vendor/asobi/LICENSE", Path.join(licenses, "asobi-LICENSE"))

    for path <- Path.wildcard("assets/vendor/*-{LICENSE,NOTICE}") do
      File.cp!(path, Path.join(licenses, Path.basename(path)))
    end

    for {app, path} <- Mix.Project.deps_paths(),
        file <- Path.wildcard(Path.join(path, "LICENSE*")),
        File.regular?(file) do
      File.cp!(file, Path.join(licenses, "#{app}-#{Path.basename(file)}"))
    end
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
      {:styler, "~> 1.12", only: [:dev, :test], runtime: false}
    ]
  end
end
