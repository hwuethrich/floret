defmodule FloretWeb.Playground.ExamplesTest do
  use ExUnit.Case, async: true

  alias FloretWeb.Playground.Examples

  @sound ~w(bands beat mic music on_beat play sounding)a

  test "the tags a sketch can show in its code match the functions it calls" do
    for example <- Examples.all() do
      assert example.level in 1..3
      assert example.features -- Examples.features() == []
      calls = MapSet.new(example.functions)
      tagged = &(&1 in example.features)
      assert tagged.(:sliders) == :slider in calls, "#{example.id} sliders"
      assert tagged.(:simulation) == :simulate in calls, "#{example.id} simulation"
      assert tagged.(:sound) == Enum.any?(@sound, &(&1 in calls)), "#{example.id} sound"
      # A simulation moves on its own.
      if tagged.(:simulation), do: assert(tagged.(:animation), "#{example.id} animation")
      assert example.description != "", "#{example.id} needs a comment at the top"
    end
  end

  test "search matches names, descriptions and functions, ignoring case and accents" do
    examples = Examples.all()
    ids = fn query, features, levels -> examples |> Examples.filter(query, features, levels) |> Enum.map(& &1.id) end

    assert ids.("", [], []) == Enum.map(examples, & &1.id)
    assert ids.("ORBIT", [], []) == [:comet_tails, :orrery]
    assert ids.("moire", [], []) == [:moire]
    assert ids.("whos", [], []) == [:whos_there]
    assert ids.("seed  maze", [], []) == [:maze]
    assert ids.("no such sketch", [], []) == []
  end

  test "features narrow the results together, levels widen them" do
    examples = Examples.all()
    ids = fn features, levels -> examples |> Examples.filter("", features, levels) |> Enum.map(& &1.id) end

    assert ids.([:sound], [3]) == [:afterglow, :event_horizon]
    assert ids.([:sound], [2, 3]) == [:disco_garden, :afterglow, :event_horizon]
    assert ids.([:sound, :sliders], []) == [:afterglow, :event_horizon]

    for example <- Examples.filter(examples, "", [:interactive, :simulation], [1, 2]) do
      assert :interactive in example.features and :simulation in example.features
      assert example.level in [1, 2]
    end
  end

  test "a thumbnail letterboxes the still to 16:9 in the sketch's background" do
    # The sunflower is square.
    sunflower = Enum.find(Examples.all(), &(&1.id == :sunflower))
    still = sunflower.source |> Floret.Script.eval() |> Floret.to_svg()
    thumbnail = Examples.thumbnail(sunflower)
    [[outer], [inner]] = Regex.scan(~r/viewBox="([^"]+)"/, thumbnail, capture: :all_but_first)
    [[background], [still_background] | _] = Regex.scan(~r/<rect [^>]*fill="([^"]+)"/, thumbnail, capture: :all_but_first)

    [_, _, width, height] = outer |> String.split() |> Enum.map(&String.to_float/1)
    assert_in_delta width / height, 16 / 9, 1.0e-9
    assert [inner] == Regex.run(~r/viewBox="([^"]+)"/, still, capture: :all_but_first)
    assert [background] == Regex.run(~r/<rect [^>]*fill="([^"]+)"/, still, capture: :all_but_first)
    assert still_background == background
  end
end
