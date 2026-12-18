defmodule Mix.Tasks.Floret.PreviewTest do
  use ExUnit.Case, async: true

  alias Mix.Tasks.Floret.Preview

  @tag :tmp_dir
  test "serves directory indexes, shared sketches and the Popcorn runtime", %{tmp_dir: root} do
    for path <- ~w(index.html playground/index.html doc/index.html assets/app.css out/index.mjs out/runtime.wasm) do
      file = Path.join(root, path)
      File.mkdir_p!(Path.dirname(file))
      File.write!(file, path)
    end

    ExUnit.CaptureIO.capture_io(fn ->
      Preview.serve([port: 0, dir: root], fn url ->
        assert {200, _, "index.html"} = get(url, "/")
        assert {301, headers, _} = get(url, "/playground?load=example:sunflower")
        assert headers["location"] == "/playground/?load=example:sunflower"
        assert {200, headers, "playground/index.html"} = get(url, headers["location"])
        assert headers["cross-origin-opener-policy"] == "same-origin"
        assert headers["cross-origin-embedder-policy"] == "require-corp"
        assert {200, _, "doc/index.html"} = get(url, "/doc/")
        assert {200, _, "assets/app.css"} = get(url, "/assets/app.css?v=0.3.0")
        assert {200, %{"content-type" => "application/wasm"}, _} = get(url, "/out/runtime.wasm")
        assert {200, %{"content-type" => "text/javascript"}, _} = get(url, "/out/index.mjs")
        assert {404, _, _} = get(url, "/out/missing.js")
      end)
    end)
  end

  defp get(url, path) do
    request = {String.to_charlist(url <> path), []}
    {:ok, {{_, status, _}, headers, body}} = :httpc.request(:get, request, [autoredirect: false], body_format: :binary)
    {status, Map.new(headers, fn {key, value} -> {to_string(key), to_string(value)} end), body}
  end
end
