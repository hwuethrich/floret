defmodule Floret.Evaluator do
  @moduledoc false
  use GenServer

  alias Floret.Script

  # Compiled sketches kept for slider reruns: the visible one, plus a couple
  # of newer runs that may have failed after compiling.
  @cache_size 3

  def start_link(_opts), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  @doc """
  Evaluate asynchronously. The caller receives {:evaluated, request_id, result}.

  `:run` compiles the source afresh. `:rerun` reuses the code compiled for
  the same source, so moving a slider calls a function instead of
  interpreting the sketch again.
  """
  def submit(source, values \\ %{}, request_id \\ make_ref(), mode \\ :run) when mode in [:run, :rerun] do
    GenServer.cast(__MODULE__, {:evaluate, self(), request_id, source, values, mode})
  end

  @impl true
  def init(nil), do: {:ok, []}

  @impl true
  def handle_cast({:evaluate, caller, request_id, source, values, mode}, cache) do
    cached = if mode == :rerun, do: List.keyfind(cache, source, 0)
    {result, cache} = run(source, values, cached && elem(cached, 1), cache)
    send(caller, {:evaluated, request_id, result})
    {:noreply, cache}
  end

  # Keep a sleeping or crashing sketch from taking the view or the next run
  # with it. A full reset is still available for failures of the VM itself.
  defp run(source, values, compiled, cache) do
    task = Task.Supervisor.async_nolink(Floret.Sketches, fn -> compile_sketch(source, values, compiled) end)

    case Task.yield(task, 5_000) || Task.shutdown(task, :brutal_kill) do
      {:ok, {result, compiled}} -> {result, remember(cache, source, compiled)}
      {:exit, reason} -> {failure("Sketch exited: #{inspect(reason)}", nil), cache}
      nil -> {failure("Timed out after 5 seconds. The sketch was stopped.", nil), cache}
    end
  end

  # Discard modules that drop out of the cache or that a new Run replaced.
  defp remember(cache, source, compiled) do
    {replaced, rest} =
      case List.keytake(cache, source, 0) do
        {{_, old}, rest} -> {List.delete([old], compiled), rest}
        nil -> {[], cache}
      end

    {kept, dropped} = Enum.split([{source, compiled} | rest], @cache_size)
    for {:ok, module} <- replaced ++ Enum.map(dropped, &elem(&1, 1)), do: Script.discard(module)
    kept
  end

  defp compile_sketch(source, values, compiled) do
    compiled = compiled || Script.compile(source, file: "sketch.exs")
    {reply, diagnostics} = Code.with_diagnostics(fn -> evaluate(source, values, compiled) end)

    case Enum.find(diagnostics, &(&1.severity == :error)) do
      nil ->
        {reply, compiled}

      %{message: message, position: position} ->
        line = if is_tuple(position), do: elem(position, 0), else: position
        {failure(message, line), compiled}
    end
  end

  defp evaluate(source, values, compiled) do
    {value, sliders} = Floret.Slider.collect(values, fn -> compiled |> call(source) |> first_frame() end)

    case value do
      %Floret.Export{picture: pic, name: name, mime: mime, data: data} ->
        Map.put(render(pic, sliders), "file", %{"name" => name, "mime" => mime, "data" => data})

      # The playground runs the rest once the player shows the first frame.
      # The runner reads the sliders with the values of this evaluation.
      {%Floret.Simulation{} = sim, scene} ->
        bindings = Map.new(sliders, &{&1.name, &1.value})

        scene
        |> render(sliders)
        |> Map.put("live", %{sim | sliders: bindings})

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

  defp call({:ok, module}, _source), do: Script.run(module)
  defp call(:error, source), do: Script.eval(source, file: "sketch.exs")

  # Draw a simulation's first state while sliders are collected, so a
  # slider read in its view gets a control.
  defp first_frame(%Floret.Simulation{} = sim), do: {sim, Floret.Simulation.scene(sim, sim.initial)}
  defp first_frame(value), do: value

  defp render(pic, sliders) do
    {reel, summary} = Floret.Asobi.compile_with_summary(pic)
    %{"ok" => true, "summary" => summary, "reel" => reel, "sliders" => sliders}
  end

  @doc false
  # Shared with Floret.Simulation.Runner, which runs sketch code after evaluate/3.
  def describe_error(kind, reason, stacktrace) do
    line = Enum.find_value(stacktrace, &sketch_line/1)

    case kind do
      :error ->
        error = Exception.normalize(:error, reason, stacktrace)
        failure(Exception.message(error), Map.get(error, :line) || line)["message"]

      _ ->
        failure(Exception.format_banner(kind, reason), line)["message"]
    end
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
