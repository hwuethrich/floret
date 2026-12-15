defmodule Pipette.Script do
  @moduledoc """
  Evaluates a Pipette sketch in source order, returning its last value.

  A top-level module definition takes effect before the next expression is
  expanded, so a sketch can define a struct and immediately use its literals.
  """

  @doc "Runs trusted Elixir source with fresh bindings and the given evaluation environment."
  def eval(source, env_or_opts \\ []) do
    env = Code.env_for_eval(env_or_opts)
    quoted = Code.string_to_quoted!(source, file: env.file, line: env.line, columns: true)

    {value, _, _} =
      quoted
      |> blocks()
      |> Enum.reduce({nil, [], env}, fn block, {_, bindings, env} ->
        Code.eval_quoted_with_env(block, bindings, env)
      end)

    value
  end

  # Keep ordinary sketches in one block. Only split after top-level definitions,
  # leaving nested code and the original expression locations intact.
  defp blocks({:__block__, _, forms}), do: Enum.chunk_while(forms, [], &collect/2, &flush/1)
  defp blocks(form), do: [form]

  defp collect({kind, _, _} = form, acc) when kind in [:defmodule, :defprotocol, :defimpl], do: flush([form | acc])

  defp collect(form, acc), do: {:cont, [form | acc]}

  defp flush([]), do: {:cont, []}
  defp flush(forms), do: {:cont, {:__block__, [], Enum.reverse(forms)}, []}
end
