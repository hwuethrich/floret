defmodule PipetteWeb.HomeLiveTest do
  use ExUnit.Case, async: true

  alias Phoenix.LiveView.Socket
  alias Pipette.Asobi
  alias PipetteWeb.AppLive
  alias PipetteWeb.HomeLive
  alias PipetteWeb.Logo
  alias PipetteWeb.Router

  test "the root opens the walkthrough without starting an editor" do
    {:ok, socket} = AppLive.mount(%{}, %{}, %Socket{})
    {:noreply, home} = AppLive.handle_params(%{}, "/", socket)
    assert home.assigns.page == :home
    assert home.assigns.visited == MapSet.new([:home])
  end

  test "the visible code reproduces the drawing and round-trips through the editor link" do
    {:ok, socket} = HomeLive.mount(%{}, %{}, %Socket{})
    assert socket.assigns.step.id == "spin"

    for {id, _} <- Logo.steps() do
      {:noreply, updated} = HomeLive.handle_event("step", %{"id" => id}, socket)
      step = updated.assigns.step
      assert step.id == id
      params = id |> Router.logo_path() |> URI.parse() |> Map.fetch!(:query) |> URI.decode_query()
      assert Router.page(params) == :playground
      assert step.source == Logo.source(params["logo"])
      assert Code.format_string!(step.source) == Code.format_string!(Styler.format(step.source, file: "logo.exs"))
      {result, _} = Code.eval_string(step.source)
      assert result == updated.assigns.scene.picture
      assert step.offset + step.added == length(String.split(step.source, "\n"))
    end

    assert {:noreply, ^socket} = HomeLive.handle_event("step", %{"id" => "unknown"}, socket)
    assert Logo.source("circle(5)") == nil
  end

  test "the logo uses six copies of one shaded drop" do
    reel = "fan" |> Logo.draw() |> Asobi.to_reel()
    assert length(reel["shapes"]) == 1
    assert [["radial", -9.6, 5, 44, _]] = reel["gradients"]
    assert ["group", parts] = reel["scene"]
    assert length(parts) == 6
  end
end
