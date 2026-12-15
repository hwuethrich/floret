defmodule Pipette.Evaluator do
  @moduledoc false
  use GenServer

  def start_link(_opts), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  @doc "Evaluate without blocking the local view. The caller receives {:evaluated, result}."
  def submit(source), do: GenServer.cast(__MODULE__, {:evaluate, self(), source})

  @impl true
  def init(nil), do: {:ok, nil}

  @impl true
  def handle_cast({:evaluate, caller, source}, state) do
    send(caller, {:evaluated, run(source)})
    {:noreply, state}
  end

  # Keep a sleeping or crashing sketch from taking the view or the next run
  # with it. A full reset is still available for failures of the VM itself.
  defp run(source) do
    task = Task.Supervisor.async_nolink(Pipette.Sketches, fn -> compile_sketch(source) end)

    case Task.yield(task, 5_000) || Task.shutdown(task, :brutal_kill) do
      {:ok, result} -> result
      {:exit, reason} -> failure("Sketch exited: #{inspect(reason)}", nil)
      nil -> failure("Timed out after 5 seconds. The sketch was stopped.", nil)
    end
  end

  defp compile_sketch(source) do
    {reply, diagnostics} = Code.with_diagnostics(fn -> evaluate(source) end)

    case Enum.find(diagnostics, &(&1.severity == :error)) do
      nil ->
        reply

      %{message: message, position: position} ->
        line = if is_tuple(position), do: elem(position, 0), else: position
        failure(message, line)
    end
  end

  defp evaluate(source) do
    {value, _bindings} = Code.eval_string(source, [], file: "sketch.exs")

    case value do
      %Pipette.Export{picture: pic, name: name, mime: mime, data: data} ->
        Map.put(render(pic), "file", %{"name" => name, "mime" => mime, "data" => data})

      pic ->
        render(pic)
    end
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

  defp render(pic) do
    %{
      "ok" => true,
      "reel" => Pipette.Asobi.to_reel(pic),
      "speedSlider" => match?(%Pipette.Scene{speed: :slider}, pic)
    }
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
