defmodule Mix.Tasks.Floret.Assets do
  @shortdoc "Builds Floret’s CSS and JavaScript with Tailwind and esbuild"
  @moduledoc """
  Runs both asset compilers with the same output directory and build mode.

      mix assets.build
      mix assets.build --watch
      mix assets.deploy --outdir=dist/assets

  Mix forwards arguments only to the last task in an alias. This task passes
  them to both compilers and keeps both watchers running in one terminal.
  """
  use Mix.Task

  @requirements ["loadpaths"]

  @impl Mix.Task
  def run(args) do
    {opts, rest} = OptionParser.parse!(args, strict: [outdir: :string, watch: :boolean, minify: :boolean])
    if rest != [], do: Mix.raise("Unexpected arguments: #{Enum.join(rest, " ")}")

    {dir, flags} = Keyword.pop(opts, :outdir, "public/assets")
    flags = OptionParser.to_argv(flags)

    # Keep the same relative play/3 paths in the playground and ExDoc.
    File.cp_r!("assets/audio", dir)

    tasks = [
      {"tailwind", ["floret", "--output=#{Path.join(dir, "app.css")}" | flags]},
      {"esbuild", ["floret", "--outdir=#{dir}" | flags]}
    ]

    run = fn {task, args} -> Mix.Task.run(task, args) end

    if opts[:watch] do
      tasks |> Enum.map(&Task.async(fn -> run.(&1) end)) |> Task.await_many(:infinity)
    else
      Enum.each(tasks, run)
    end
  end
end
