defmodule Mix.Tasks.Floret.Dev do
  @shortdoc "Builds, serves and watches Floret"
  @moduledoc """
  Runs the Popcorn build when sources change. Refresh the browser to pick up changes.

      mix popcorn.dev
      mix popcorn.dev --port 4001
      mix popcorn.dev --dir dist --out-dir dist/out

  Use `mix floret.preview` to serve an existing build without a watcher.
  """
  use Mix.Task

  alias Mix.Tasks.Floret.Preview

  @requirements ["loadpaths"]
  @sources ~w(lib config priv/examples assets docs/learn mix.exs public/index.html)

  @impl Mix.Task
  def run(args) do
    {opts, rest} = OptionParser.parse!(args, strict: [port: :integer, dir: :string, out_dir: :string])
    if rest != [], do: Mix.raise("Unexpected arguments: #{Enum.join(rest, " ")}")

    cook_args = opts |> Keyword.take([:out_dir]) |> OptionParser.to_argv()
    if !cook(cook_args), do: Mix.raise("Initial Popcorn build failed")

    Preview.serve(opts, fn _url ->
      {:ok, _} = Application.ensure_all_started(:file_system)

      case FileSystem.start_link(dirs: @sources) do
        {:ok, watcher} ->
          :ok = FileSystem.subscribe(watcher)
          watch(watcher, cook_args)

        _ ->
          Mix.shell().error("File watching unavailable. On Linux, install inotify-tools. Serving the initial build.")
          Process.sleep(:infinity)
      end
    end)
  end

  # A fresh Mix process picks up changes to the project and compile-time config.
  defp cook(args), do: Mix.shell().cmd({"mix", ["popcorn.cook" | args]}) == 0

  defp watch(watcher, args, timeout \\ :infinity) do
    receive do
      {:file_event, ^watcher, :stop} -> Mix.raise("File watcher stopped")
      {:file_event, ^watcher, {_path, _events}} -> watch(watcher, args, 200)
    after
      timeout ->
        if cook(args) do
          Mix.shell().info("Floret rebuilt. Refresh the browser.")
        else
          Mix.shell().error("Build failed. Waiting for changes.")
        end

        watch(watcher, args)
    end
  end
end
