defmodule Mix.Tasks.Floret.Preview do
  @shortdoc "Serves an existing static Floret build on loopback"
  @moduledoc """
  Serves the files in `public/` with the isolation headers needed by Popcorn.

      mix floret.preview
      mix floret.preview --dir dist --port 4001
  """
  @behaviour :httpd_custom_api

  use Mix.Task

  @requirements ["loadpaths"]

  @impl Mix.Task
  def run(args) do
    {opts, rest} = OptionParser.parse!(args, strict: [port: :integer, dir: :string])
    if rest != [], do: Mix.raise("Unexpected arguments: #{Enum.join(rest, " ")}")
    serve(opts, fn _url -> Process.sleep(:infinity) end)
  end

  @doc false
  def serve(opts, run) do
    dir = Keyword.get(opts, :dir, "public")
    port = Keyword.get(opts, :port, 4000)
    if !File.dir?(dir), do: Mix.raise("Missing directory #{dir}. Run mix floret.build first.")
    if port not in 0..65_535, do: Mix.raise("Invalid port #{port}")

    {:ok, _} = Application.ensure_all_started(:inets)
    server = dir |> Path.expand() |> String.to_charlist() |> start(port)

    try do
      [port: actual] = :httpd.info(server, [:port])
      url = "http://127.0.0.1:#{actual}"
      Mix.shell().info("Serving #{dir} at #{url}/")
      run.(url)
    after
      :inets.stop(:httpd, server)
    end
  end

  defp start(root, port) do
    config = [
      bind_address: {127, 0, 0, 1},
      port: port,
      server_name: ~c"localhost",
      server_root: root,
      document_root: root,
      modules: [:mod_alias, :mod_range, :mod_get, :mod_head],
      directory_index: [~c"index.html"],
      # OTP checks the directory index before splitting off a query string.
      re_write: {~c"((?:/[a-zA-Z0-9_-]+)*/)[?].*$", root ++ ~c"\\1index.html"},
      mime_types: mime_types(),
      customize: __MODULE__
    ]

    case :inets.start(:httpd, config) do
      {:ok, pid} ->
        pid

      {:error, _} when port != 0 ->
        Mix.shell().info("Could not listen on port #{port}. Choosing a free port.")
        start(root, 0)

      {:error, reason} ->
        Mix.raise("Could not start preview server: #{inspect(reason)}")
    end
  end

  defp mime_types do
    for ext <- ~w(html css js mjs json wasm svg ico png mp3 woff woff2) do
      {String.to_charlist(ext), String.to_charlist(MIME.type(ext))}
    end
  end

  @impl :httpd_custom_api
  def response_default_headers do
    [
      {~c"cross-origin-opener-policy", ~c"same-origin"},
      {~c"cross-origin-embedder-policy", ~c"require-corp"},
      {~c"cache-control", ~c"no-cache"}
    ]
  end
end
