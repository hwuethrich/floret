defmodule FloretWeb.Playground.SessionTest do
  use ExUnit.Case, async: true

  alias FloretWeb.Playground.Session

  defp result(radius) do
    %{
      "ok" => true,
      "reel" => %{"shapes" => [["circle", radius]]},
      "summary" => %{interactive: false, shapes: 1, period: nil},
      "sliders" => [%{name: "radius", value: radius}],
      "file" => %{"name" => "circle.svg", "mime" => "image/svg+xml", "data" => "file contents"}
    }
  end

  setup do
    {running, {:evaluate, 1, "original", %{}, :run}} = Session.run(%Session{}, "original")
    {rendering, {:render, payload}} = Session.evaluated(running, 1, result(1))
    assert payload.file["data"] == "file contents"
    assert rendering.candidate.download == %{name: "circle.svg", label: "Download SVG"}
    refute Map.has_key?(rendering.candidate, :reel)
    {ready, :none} = Session.rendered(rendering, 1)
    %{ready: ready}
  end

  test "a failed evaluation cannot change the source, controls or export behind the drawing", %{ready: ready} do
    {running, {:evaluate, 2, "bad", _, :run}} = Session.run(ready, "bad")
    assert {^running, :none} = Session.adjust(running, 1, %{"radius" => 3})
    {failed, :none} = Session.evaluated(running, 2, %{"ok" => false, "message" => "bad input"})
    assert failed.error == "bad input"
    assert failed.preview == ready.preview
    assert {_, {:evaluate, 3, "original", %{"radius" => 2}, :rerun}} = Session.adjust(failed, 1, %{"radius" => 2})
  end

  test "the browser can reject a render without losing the last working preview", %{ready: ready} do
    {running, _} = Session.run(ready, "next")
    {rendering, {:render, %{request_id: 2}}} = Session.evaluated(running, 2, result(8))
    assert rendering.preview == ready.preview
    {failed, :none} = Session.render_failed(rendering, 2, "unsupported")
    assert failed.status == :error
    assert failed.preview == ready.preview
    assert {^failed, :none} = Session.rendered(failed, 2)
  end

  test "late evaluator and renderer messages cannot overwrite a newer link", %{ready: ready} do
    {running, _} = Session.run(ready, "old")
    {new, {:evaluate, 3, "new", _, :run}} = Session.open(running, "new")
    assert {^new, :none} = Session.evaluated(new, 2, result(3))
    {rendering, {:render, %{request_id: 3}}} = Session.evaluated(new, 3, result(7))
    assert {^rendering, :none} = Session.render_failed(rendering, 2, "too late")
    assert {^rendering, :none} = Session.rendered(rendering, 2)
    {done, :none} = Session.rendered(rendering, 3)
    assert done.preview.source == "new"
    assert {^done, :none} = Session.adjust(done, 1, %{"radius" => 1})
  end

  test "only the latest slider snapshot is evaluated after the renderer responds", %{ready: ready} do
    {moving, {:evaluate, 2, "original", %{"radius" => 2}, :rerun}} = Session.adjust(ready, 1, %{"radius" => 2})
    {moving, :none} = Session.adjust(moving, 1, %{"radius" => 5})
    {moving, {:render, %{request_id: 2, revision: 1}}} = Session.evaluated(moving, 2, result(2))
    {moving, :none} = Session.adjust(moving, 1, %{"radius" => 9})
    {moving, {:evaluate, 3, "original", %{"radius" => 9}, :rerun}} = Session.rendered(moving, 2)
    assert moving.preview.sliders == ready.preview.sliders
    {moving, {:render, %{request_id: 3, revision: 1}}} = Session.evaluated(moving, 3, result(9))
    {done, :none} = Session.rendered(moving, 3)
    assert done.status == :ready
    assert [%{value: 9}] = done.preview.sliders
    assert done.preview.details == "1 shape · Interactive"
    assert {_, {:evaluate, 4, "original", values, :run}} = Session.run(done, "original")
    assert values == %{}
  end
end
