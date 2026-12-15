defmodule Sketch.Evaluator do
  @moduledoc false
  use GenServer

  def start_link(_opts), do: GenServer.start_link(__MODULE__, nil, name: :evaluator)

  @impl true
  def init(nil), do: {:ok, nil}

  @impl true
  def handle_call(["eval", source], _from, state) do
    {reply, diagnostics} = Code.with_diagnostics(fn -> evaluate(source) end)

    case Enum.find(diagnostics, &(&1.severity == :error)) do
      nil ->
        {:reply, reply, state}

      %{message: message, position: position} ->
        line = if is_tuple(position), do: elem(position, 0), else: position
        {:reply, failure(message, line), state}
    end
  end

  defp evaluate(source) do
    {value, _bindings} = Code.eval_string(source, [], file: "sketch.exs")
    %{"ok" => true, "reel" => Sketch.Asobi.to_reel(value)}
  rescue
    error ->
      line = Map.get(error, :line) || Enum.find_value(__STACKTRACE__, &sketch_line/1)
      failure(Exception.message(error), line)
  catch
    kind, reason ->
      failure(
        Exception.format_banner(kind, reason),
        Enum.find_value(__STACKTRACE__, &sketch_line/1)
      )
  end

  defp failure(message, line) do
    message =
      if is_integer(line) and line > 0 and not String.contains?(message, "sketch.exs:"),
        do: "sketch.exs:#{line} — #{message}",
        else: message

    %{"ok" => false, "message" => message}
  end

  defp sketch_line({_, _, _, info}) do
    if info[:file] == ~c"sketch.exs", do: info[:line]
  end
end
