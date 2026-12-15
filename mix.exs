defmodule Pipette.MixProject do
  use Mix.Project

  def project do
    [
      app: :pipette,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      consolidate_protocols: false,
      aliases: ["popcorn.cook": &cook/1],
      deps: deps()
    ]
  end

  # LocalLiveView selects its browser dispatcher at compile time.
  def cli, do: [default_target: :wasm]

  def application do
    [
      extra_applications: [:logger],
      mod: {Pipette.Application, []}
    ]
  end

  # popcorn.dev calls this same task on each rebuild. Run esbuild after
  # Popcorn replaces the output directory and keep both clients together.
  defp cook(args) do
    # A dev watcher inherits the target it started with, even across changes
    # to this project. Never overwrite a working bundle with the host app.
    if Mix.target() != :wasm do
      Mix.raise("Pipette requires MIX_TARGET=wasm. Restart mix popcorn.dev with the default target.")
    end

    Mix.Task.run("popcorn.cook", args)
    {options, _} = OptionParser.parse!(args, strict: [out_dir: :string])
    out = Keyword.get(options, :out_dir, "public/out")
    Mix.Task.run("esbuild", ["live", "--outfile=#{Path.join(out, "live.js")}"])

    index = PipetteWeb.Playground.FunctionIndex.build()

    File.write!(Path.join(out, "functions.js"), [
      "export default ",
      JSON.encode_to_iodata!(index),
      ";\n"
    ])

    licenses = Path.join(out, "licenses")
    File.mkdir_p!(licenses)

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
