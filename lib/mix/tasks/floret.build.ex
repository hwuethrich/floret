defmodule Mix.Tasks.Floret.Build do
  @shortdoc "Builds the static Floret playground"
  @moduledoc """
  Packages the browser runtime, editor documentation, licenses and frontend bundles.

      mix floret.build
      MIX_ENV=prod mix floret.build --out-dir public/out

  Popcorn replaces the specified output directory (default `public/out`).
  Adjacent directories hold the JavaScript and CSS bundles in `assets/`
  and the static entry point for direct visits in `playground/`.
  Production builds minify both bundles.
  """
  use Mix.Task

  alias FloretWeb.Playground.DocExamples
  alias FloretWeb.Playground.FunctionIndex
  alias Mix.Tasks.Popcorn.Cook

  @requirements ["compile"]

  @impl Mix.Task
  def run(args) do
    if Mix.target() != :wasm do
      Mix.raise("Floret requires MIX_TARGET=wasm. Restart mix popcorn.dev with the default target.")
    end

    {options, _} = OptionParser.parse!(args, strict: Cook.switches())
    out = Keyword.get(options, :out_dir, "public/out")
    root = Path.dirname(out)
    assets_task = if Mix.env() == :prod, do: "assets.deploy", else: "assets.build"

    # Call the original task directly because the popcorn.cook alias points here.
    Cook.run(args)
    Mix.Task.run(assets_task, ["--outdir=#{Path.join(root, "assets")}"])
    write_playground(root)
    write_index(Path.join(out, "functions.js"))
    copy_licenses(Path.join(out, "licenses"))
  end

  # A directory index makes direct visits and reloads work on static hosts.
  defp write_playground(root) do
    dir = Path.join(root, "playground")
    File.mkdir_p!(dir)
    html = "public/index.html" |> File.read!() |> String.replace("./assets/", "../assets/")
    File.write!(Path.join(dir, "index.html"), html)
  end

  defp write_index(path) do
    File.write!(path, [
      "export default ",
      JSON.encode_to_iodata!(FunctionIndex.build()),
      ";\nexport const docExamples = ",
      JSON.encode_to_iodata!(DocExamples.build()),
      ";\n"
    ])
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
end
