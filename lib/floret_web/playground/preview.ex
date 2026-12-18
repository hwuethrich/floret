defmodule FloretWeb.Playground.Preview do
  @moduledoc """
  The source and controls for one rendered sketch. The reel and download
  bytes are sent to the browser once and never stored in the session.
  """

  defstruct [:source, :download, revision: 0, sliders: [], details: ""]

  def new(source, revision, result) do
    %__MODULE__{
      source: source,
      revision: revision,
      sliders: result["sliders"],
      details: if(result["live"], do: "Live", else: describe(result["summary"], result["sliders"])),
      download: download(result["file"])
    }
  end

  def payload(preview, request_id, result) do
    %{
      request_id: request_id,
      revision: preview.revision,
      interactive: preview.sliders != [],
      live: result["live"] != nil,
      # A slider changed a running simulation, which keeps its current frame.
      continue: result["continue"] == true,
      reel: result["reel"],
      file: result["file"]
    }
  end

  defp download(nil), do: nil

  defp download(%{"name" => name, "mime" => mime}) do
    %{name: name, label: if(mime == "text/html", do: "Download HTML", else: "Download SVG")}
  end

  defp describe(summary, sliders) do
    motion =
      cond do
        summary.interactive or sliders != [] -> "Interactive"
        is_nil(summary.period) -> "Still"
        summary.period == :mixed -> "Animated"
        true -> "#{seconds(summary.period)}s loop"
      end

    case summary.shapes do
      0 -> motion
      1 -> "1 shape · #{motion}"
      n -> "#{n} shapes · #{motion}"
    end
  end

  defp seconds(n) when trunc(n) == n, do: trunc(n)
  defp seconds(n), do: n
end
