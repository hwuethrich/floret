defmodule FloretWeb.GuideLive.Chapters.Noise do
  @moduledoc "Seeds and noise."
  use FloretWeb, :html

  import FloretWeb.GuideComponents

  alias FloretWeb.GuideLive.ComparisonComponent
  alias FloretWeb.GuideLive.Examples

  def render(assigns) do
    ~H"""
    <p>
      A seed gives a random pattern a repeatable starting point. Choose a seed
      for scattered objects. Sample nearby points in a noise field when you want
      neighboring values to change gradually.
    </p>
    <h3>Find the same stars twice</h3>
    <p>
      <code>scattered</code> picks a position for each star inside a rectangle
      100 units wide and 60 units tall. Switch seeds, then go back to <strong>Seed 5</strong>. Each star returns to its original spot.
    </p>
    <.live_component
      module={ComparisonComponent}
      id="example-seed"
      options={Examples.options(:seed)}
      label="Star positions"
      alt="Twenty-eight gold and turquoise stars scattered across the sky"
    />
    <p>
      Change the palette in the playground and keep the seed. The colors change
      while the positions stay fixed. To give the same stars more room, increase
      both <code>over:</code> and the canvas <code>size:</code>.
    </p>
    <h3>Draw a ridgeline with noise</h3>
    <p>
      <code>noise</code> returns a number between zero and one. Each step across
      this landscape advances the input by a tenth. Nearby samples have similar
      heights, so the peaks and valleys flow into one another.
    </p>
    <.example name={:hills} alt="A gently rolling ridge filled with a turquoise to violet gradient" />
    <p>
      Multiplying by 20 keeps the ridge above the base at <code>y = 24</code>.
      The <code>++</code> operator adds the two bottom corners to the list before
      the path closes.
    </p>
    <p>
      For rough terrain, try <code>x / 3</code>. For broader hills, try <code>x / 20</code>. Keep the seed fixed while you compare.
    </p>
    """
  end
end
