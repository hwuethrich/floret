defmodule FloretWeb.Playground.Session do
  @moduledoc """
  Pure transitions for one playground. Each returns the next session and
  at most one action for the LiveView to perform.

  A revision identifies a sketch across slider updates. Each evaluation and
  its renderer acknowledgement share a unique request ID within that revision.
  A run compiles the source. A slider update reruns the compiled sketch
  behind the visible preview with new values.
  """

  alias FloretWeb.Playground.Preview

  defstruct status: :ready,
            error: nil,
            request_id: 0,
            running: nil,
            candidate: nil,
            pending: nil,
            preview: %Preview{}

  def run(%{status: :busy} = session, _source), do: {session, :none}
  def run(session, source), do: open(session, source)

  # A new link supersedes any work still running when we left the page.
  def open(session, source) do
    evaluate(session, source, session.request_id + 1, %{}, :run)
  end

  def adjust(%{preview: preview} = session, revision, values) do
    cond do
      revision != preview.revision or preview.sliders == [] ->
        {session, :none}

      is_nil(session.running) ->
        evaluate(session, preview.source, revision, values, :rerun)

      session.running.revision == revision ->
        # During a drag only the most recent complete snapshot matters.
        {%{session | pending: values}, :none}

      true ->
        {session, :none}
    end
  end

  def evaluated(%{request_id: id, running: run, candidate: nil} = session, id, result) when not is_nil(run) do
    if result["ok"] do
      candidate = Preview.new(run.source, run.revision, result)
      {%{session | candidate: candidate}, {:render, Preview.payload(candidate, id, result)}}
    else
      finish(session, result["message"])
    end
  end

  def evaluated(session, _, _), do: {session, :none}

  # Only replace the controls and the source behind them once the renderer
  # accepts the drawing. A failed run leaves the previous preview usable.
  def rendered(%{request_id: id, candidate: %Preview{} = preview} = session, id) do
    # Keep the slider under the pointer while a newer snapshot is queued.
    preview = if session.pending, do: %{preview | sliders: session.preview.sliders}, else: preview
    finish(%{session | preview: preview}, nil)
  end

  def rendered(session, _), do: {session, :none}

  def render_failed(%{request_id: id, candidate: %Preview{}} = session, id, message), do: finish(session, message)
  def render_failed(session, _, _), do: {session, :none}

  # PROTOTYPE: a live simulation failed after its first frame was shown.
  def sim_failed(session, message), do: %{session | status: :error, error: message}

  defp finish(%{pending: values, preview: preview} = session, _) when is_map(values) do
    evaluate(session, preview.source, preview.revision, values, :rerun)
  end

  defp finish(session, error) do
    status = if error, do: :error, else: :ready
    {%{session | status: status, error: error, running: nil, candidate: nil}, :none}
  end

  defp evaluate(session, source, revision, values, mode) do
    id = session.request_id + 1
    run = %{source: source, revision: revision}
    session = %{session | request_id: id, running: run, status: :busy, error: nil, pending: nil, candidate: nil}
    {session, {:evaluate, id, source, values, mode}}
  end
end
