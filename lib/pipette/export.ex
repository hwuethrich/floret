defmodule Pipette.Export do
  @moduledoc """
  A portable file value. In the browser the evaluator offers it as a download.
  On the BEAM use File.write!(file.name, file.data) to persist it.
  """
  @enforce_keys [:picture, :name, :data, :mime]
  defstruct [:picture, :name, :data, :mime]

  @vendor Path.expand("../../public/vendor/asobi", __DIR__)
  for file <- ~w(LICENSE check.js paint.js screen.js player.js) do
    @external_resource Path.join(@vendor, file)
  end

  @license File.read!(Path.join(@vendor, "LICENSE"))
  @speed_js Path.expand("../../public/speed.js", __DIR__)
  @speed_css Path.expand("../../public/speed.css", __DIR__)
  @external_resource @speed_js
  @external_resource @speed_css
  @slider File.read!(@speed_js)
  @styles File.read!(@speed_css)

  @scripts Enum.map_join(~w(check paint screen player), "\n", fn name ->
             File.read!(Path.join(@vendor, name <> ".js"))
           end)

  def file(pic, name) do
    {mime, data} =
      case Path.extname(name) do
        ".svg" -> {"image/svg+xml", Pipette.SVG.render(pic, [])}
        ".html" -> {"text/html", html(pic)}
        _ -> raise ArgumentError, "Choose a .svg or .html file name"
      end

    %__MODULE__{picture: pic, name: name, data: data, mime: mime}
  end

  def html(pic) do
    reel = Pipette.Asobi.to_reel(pic)

    if reel["song"] && not String.starts_with?(reel["song"]["src"], "data:"),
      do: raise(ArgumentError, "Embed the audio as a data URI for a portable HTML file")

    json = reel |> JSON.encode!() |> String.replace("<", "\\u003c")
    slider? = match?(%Pipette.Scene{speed: :slider}, pic)

    """
    <!doctype html>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Pipette</title>
    <style>body{margin:0;height:100dvh;display:flex;flex-direction:column}#stage{flex:1;min-height:0}
    #{if slider?, do: @styles}
    </style>
    <div id="stage"></div>
    <script>/* #{@license} */
    #{@scripts}
    </script>
    <script type="module">
    #{if slider?, do: @slider}
    const stage = document.querySelector("#stage");
    const player = AsobiPlayer.mount(stage, {controls:false, knobs:true, code:false});
    const reel = AsobiCheck.reel(#{json});
    #{if slider?, do: "updateWithSpeed(player, reel, stage)", else: "player.update(reel)"};
    </script>
    """
  end
end
