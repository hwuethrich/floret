defmodule FloretWeb.StaticServer do
  @moduledoc """
  Serves `public/` to the browser tests like a static host.

  `:prefix` simulates a project path such as GitHub Pages' `/floret/`.
  `isolation: false` omits the cross-origin isolation headers, as on hosts
  that cannot set them.
  """
  @behaviour Plug

  import Plug.Conn

  @root Path.expand("../../public", __DIR__)

  @doc "Starts a server for the current test and returns its base URL."
  def start_supervised!(opts \\ []) do
    opts |> child_spec() |> ExUnit.Callbacks.start_supervised!() |> url(opts)
  end

  @doc "Starts a server linked to the caller and returns its base URL."
  def start_link!(opts \\ []) do
    {Bandit, bandit_opts} = child_spec(opts)
    {:ok, pid} = Bandit.start_link(bandit_opts)
    url(pid, opts)
  end

  defp child_spec(opts) do
    {Bandit, plug: {__MODULE__, opts}, ip: :loopback, port: 0, startup_log: false}
  end

  defp url(pid, opts) do
    {:ok, {_ip, port}} = ThousandIsland.listener_info(pid)
    "http://127.0.0.1:#{port}#{Keyword.get(opts, :prefix, "/")}"
  end

  @impl Plug
  def init(opts), do: {Keyword.get(opts, :prefix, "/"), Keyword.get(opts, :isolation, true)}

  @impl Plug
  def call(conn, {prefix, isolation}) do
    request_path = URI.decode(conn.request_path)

    if String.starts_with?(request_path, prefix) do
      path = "/" <> String.replace_prefix(request_path, prefix, "")
      respond(conn, path, isolation)
    else
      send_resp(conn, 404, "")
    end
  end

  # Static hosts redirect directories to their index.
  defp respond(conn, path, _isolation) when path in ["/doc", "/playground"] do
    query = if conn.query_string == "", do: "", else: "?" <> conn.query_string

    conn
    |> put_resp_header("location", conn.request_path <> "/" <> query)
    |> send_resp(301, "")
  end

  defp respond(%{method: "GET"} = conn, path, isolation) do
    file = Path.expand("." <> path <> if(String.ends_with?(path, "/"), do: "index.html", else: ""), @root)

    with true <- String.starts_with?(file, @root <> "/"),
         {:ok, data} <- File.read(file) do
      conn
      |> put_resp_header("content-type", content_type(file))
      |> merge_resp_headers(if isolation, do: isolation_headers(), else: [])
      |> put_resp_header("cache-control", "no-cache")
      |> send_resp(200, data)
    else
      false -> send_resp(conn, 403, "")
      {:error, _} -> send_resp(conn, 404, "")
    end
  end

  defp respond(conn, _path, _isolation), do: send_resp(conn, 403, "")

  defp content_type(file) do
    case MIME.from_path(file) do
      "text/html" -> "text/html; charset=utf-8"
      type -> type
    end
  end

  defp isolation_headers do
    [{"cross-origin-opener-policy", "same-origin"}, {"cross-origin-embedder-policy", "require-corp"}]
  end
end
