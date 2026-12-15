defmodule Pipette.Evaluator do
  @moduledoc false
  use GenServer

  def start_link(_opts), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  @doc "Evaluate without blocking the local view. The caller receives {:evaluated, result}."
  def submit(source, values \\ %{}), do: GenServer.cast(__MODULE__, {:evaluate, self(), source, values})

  @impl true
  def init(nil), do: {:ok, nil}

  @impl true
  def handle_cast({:evaluate, caller, source, values}, state) do
    send(caller, {:evaluated, run(source, values)})
    {:noreply, state}
  end

  # Keep a sleeping or crashing sketch from taking the view or the next run
  # with it. A full reset is still available for failures of the VM itself.
  defp run(source, values) do
    task = Task.Supervisor.async_nolink(Pipette.Sketches, fn -> compile_sketch(source, values) end)

    case Task.yield(task, 5_000) || Task.shutdown(task, :brutal_kill) do
      {:ok, result} -> result
      {:exit, reason} -> failure("Sketch exited: #{inspect(reason)}", nil)
      nil -> failure("Timed out after 5 seconds. The sketch was stopped.", nil)
    end
  end

  defp compile_sketch(source, values) do
    {reply, diagnostics} = Code.with_diagnostics(fn -> evaluate(source, values) end)

    case Enum.find(diagnostics, &(&1.severity == :error)) do
      nil ->
        reply

      %{message: message, position: position} ->
        line = if is_tuple(position), do: elem(position, 0), else: position
        failure(message, line)
    end
  end

  defp evaluate(source, values) do
    {{value, _bindings}, sliders} =
      Pipette.Slider.collect(values, fn -> Code.eval_string(source, [], file: "sketch.exs") end)

    case value do
      %Pipette.Export{picture: pic, name: name, mime: mime, data: data} ->
        Map.put(render(pic, sliders), "file", %{"name" => name, "mime" => mime, "data" => data})

      pic ->
        render(pic, sliders)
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

  defp render(pic, sliders) do
    {reel, specs} = Pipette.Asobi.compile(pic)

    %{
      "ok" => true,
      "reel" => reel,
      "knobs" => Pipette.Slider.knobs(specs, sliders),
      "sliders" => sliders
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
