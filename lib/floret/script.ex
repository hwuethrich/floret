defmodule Floret.Script do
  @moduledoc """
  Evaluates a Floret sketch in source order, returning its last value.

  A top-level module definition takes effect before the next expression is
  expanded, so a sketch can define a struct and immediately use its literals.
  """

  @definitions [:defmodule, :defprotocol, :defimpl]
  @directives [:import, :alias, :require]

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

  @doc """
  Compiles trusted Elixir source into a module for `run/1`, which returns
  the sketch's last value. Calling it again is much faster than `eval/2`.

  Top-level definitions are evaluated once, in source order, with the imports,
  aliases and requires that precede them. Every other top-level expression
  runs on each call. Returns `{:ok, module}`, or `:error` when the sketch
  cannot be compiled this way. Use `eval/2` in that case, which also reports
  any error in the sketch. The caller owns the module and can `discard/1` it.
  """
  def compile(source, env_or_opts \\ []) do
    env = Code.env_for_eval(env_or_opts)
    quoted = Code.string_to_quoted!(source, file: env.file, line: env.line, columns: true)
    forms = top_level(quoted)
    body = Enum.reject(forms, &definition?/1)

    # Code.eval_quoted_with_env/3 shows these values to the sketch. Bindings,
    # nested definitions and `use` behave differently inside a function.
    if body == [] or Enum.any?(body, &special?/1) do
      :error
    else
      # Keep diagnostics from this attempt out of the caller's report. If it
      # fails, eval/2 runs the sketch and reports the error in source order.
      {result, _diagnostics} = Code.with_diagnostics(fn -> define(forms, body, env) end)
      result
    end
  rescue
    _ -> :error
  catch
    _, _ -> :error
  end

  @doc "Runs a module returned by `compile/2`."
  def run(module) do
    {:sketch, value} = module.__run__()
    value
  end

  @doc "Removes a module returned by `compile/2` unless a process still runs its code."
  def discard(module) do
    :code.delete(module)
    :code.soft_purge(module)
  end

  defp define(forms, body, env) do
    # The body repeats the directives, so the function starts from the
    # original environment. Definitions see the directives before them.
    Enum.reduce(forms, env, fn form, scope ->
      if definition?(form) or directive?(form) do
        {_, _, scope} = Code.eval_quoted_with_env(form, [], scope)
        scope
      else
        scope
      end
    end)

    module = Module.concat(Floret.Script, "Sketch#{System.unique_integer([:positive])}")
    # Wrap the value so the last call is not a tail call. Its stack frame
    # then keeps the sketch line for errors, as in eval/2.
    definition = quote(do: def(__run__, do: {:sketch, unquote({:__block__, [], body})}))
    Module.create(module, definition, env)
    {:ok, module}
  rescue
    _ -> :error
  catch
    _, _ -> :error
  end

  defp top_level({:__block__, _, forms}), do: forms
  defp top_level(form), do: [form]

  defp definition?({kind, _, _}), do: kind in @definitions
  defp definition?(_), do: false

  defp directive?({kind, _, _}), do: kind in @directives
  defp directive?(_), do: false

  defp special?(form) do
    form
    |> Macro.prewalk(false, fn
      {kind, _, _} = node, found when is_atom(kind) ->
        {node, found or kind in [:use, :binding, :__MODULE__, :__ENV__, :__CALLER__] or kind in @definitions}

      node, found ->
        {node, found}
    end)
    |> elem(1)
  end

  # Keep ordinary sketches in one block. Only split after top-level definitions,
  # leaving nested code and the original expression locations intact.
  defp blocks({:__block__, _, forms}), do: Enum.chunk_while(forms, [], &collect/2, &flush/1)
  defp blocks(form), do: [form]

  defp collect({kind, _, _} = form, acc) when kind in @definitions, do: flush([form | acc])

  defp collect(form, acc), do: {:cont, [form | acc]}

  defp flush([]), do: {:cont, []}
  defp flush(forms), do: {:cont, {:__block__, [], Enum.reverse(forms)}, []}
end
