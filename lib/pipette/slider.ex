defmodule Pipette.Slider do
  @moduledoc false

  # Each evaluation runs in a fresh task. Keep the bindings local to the task
  # so value/1 can return an ordinary number, even inside another function.
  def collect(values, fun) do
    previous = Process.put(__MODULE__, %{values: values, controls: %{}, order: []})

    try do
      result = fun.()
      %{controls: controls, order: order} = Process.get(__MODULE__)
      {result, Enum.map(Enum.reverse(order), &Map.fetch!(controls, &1))}
    after
      if previous, do: Process.put(__MODULE__, previous), else: Process.delete(__MODULE__)
    end
  end

  def new(name, %Range{first: first, last: last, step: stride}, opts) when first < last and stride > 0 do
    opts = Keyword.validate!(opts, default: first, step: stride)
    step = opts[:step]

    if !(is_number(step) and step > 0 and step <= last - first) do
      raise ArgumentError, "Slider step must be positive and fit in the range"
    end

    spec = %{name: label(name), min: first, max: last, step: step, default: opts[:default]}

    case number(spec, spec.default) do
      nil -> raise ArgumentError, "Slider #{spec.name} needs a default on a step inside its range"
      default -> %{spec | default: default}
    end
  end

  def new(_, _, _), do: raise(ArgumentError, "Use an increasing slider range, such as 3..16")

  def read(spec), do: bind(spec, Process.get(__MODULE__))

  # Asobi expects normalized positions. A slider also read by Elixir has a
  # single visible control, with the player's input following that control.
  def knobs(specs, controls) do
    controls = Map.new(controls, &{&1.name, &1})

    for {name, spec} <- specs, into: %{} do
      control = controls[name]
      if control, do: check!(spec, control)
      value = if control, do: control.value, else: spec.default
      span = spec.max - spec.min
      {name, %{position: (value - spec.min) / span, step: spec.step / span, linked: control != nil}}
    end
  end

  def current_controls do
    case Process.get(__MODULE__) do
      nil -> []
      state -> Map.values(state.controls)
    end
  end

  def check!(spec, other) do
    if Map.delete(other, :value) != spec do
      raise ArgumentError, "Slider #{spec.name} has conflicting ranges, steps or defaults"
    end
  end

  defp label(name) when is_atom(name) and not is_nil(name), do: name |> Atom.to_string() |> label()

  defp label(name) when is_binary(name) do
    case String.trim(name) do
      "" -> raise ArgumentError, "Give the slider a name"
      name -> name
    end
  end

  defp label(_), do: raise(ArgumentError, "Use an atom or string for the slider name")

  # In a plain Elixir script there is no interactive session.
  defp bind(spec, nil), do: spec.default

  defp bind(%{name: name} = spec, state) do
    case Map.fetch(state.controls, name) do
      :error ->
        value = number(spec, state.values[name]) || spec.default
        controls = Map.put(state.controls, name, Map.put(spec, :value, value))
        Process.put(__MODULE__, %{state | controls: controls, order: [name | state.order]})
        value

      {:ok, control} ->
        check!(spec, control)
        control.value
    end
  end

  # Only accept values on the declared grid. JSON may encode a whole number
  # as a float, but repeat/2 and integer ranges must still receive integers.
  defp number(%{min: low, max: high, step: step}, n) when is_number(n) and n >= low and n <= high do
    ticks = (n - low) / step
    index = round(ticks)

    if abs(index - ticks) < 1.0e-8 do
      if is_integer(step), do: low + index * step, else: n * 1.0
    end
  end

  defp number(_, _), do: nil
end
