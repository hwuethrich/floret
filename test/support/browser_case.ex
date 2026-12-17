defmodule FloretWeb.BrowserCase do
  @moduledoc """
  Runs a test in Chrome against the static build in `public/`.

  Tests get PhoenixTest's `conn` and the raw Playwright `page` and `context`
  of the same session. Use PhoenixTest for navigation and plain interactions,
  and Playwright for canvas pixels, audio, events and timing.
  """
  use ExUnit.CaseTemplate

  alias Playwright.Locator
  alias Playwright.Page

  require ExUnit.Assertions

  using opts do
    quote do
      use PhoenixTest.Playwright.Case, unquote(opts)

      import FloretWeb.BrowserCase

      alias Playwright.Browser
      alias Playwright.BrowserContext
      alias Playwright.Keyboard
      alias Playwright.Locator
      alias Playwright.Mouse
      alias Playwright.Page
      alias Playwright.Request
      alias Playwright.Response

      @moduletag :browser

      setup %{conn: conn} do
        PhoenixTest.Playwright.unwrap(conn, &send(self(), {:session, &1}))
        assert_received {:session, %{page: page, context: context}}
        [page: page, context: context]
      end
    end
  end

  @doc "Collects values from Playwright listeners, which run in their own processes."
  def collector do
    {:ok, pid} = Agent.start_link(fn -> [] end)
    pid
  end

  def collect(collector, value), do: Agent.update(collector, &[value | &1])
  def collected(collector), do: collector |> Agent.get(& &1) |> Enum.reverse()
  def clear(collector), do: Agent.update(collector, fn _ -> [] end)

  @doc "Waits until the canvas shows every color, given as `0xRRGGBB`."
  def has_colors(page, colors) do
    Page.wait_for_function!(
      page,
      """
      expected => {
        const canvas = document.querySelector("#stage canvas");
        const { width, height } = canvas;
        const { data } = canvas.getContext("2d").getImageData(0, 0, width, height);
        const missing = new Set(expected);
        for (let i = 0; i < data.length; i += 16) {
          missing.delete(data[i] * 65536 + data[i + 1] * 256 + data[i + 2]);
          if (!missing.size) return true;
        }
      }
      """,
      colors
    )
  end

  @doc "Waits until the stage canvas changes."
  def animates(page) do
    Page.evaluate!(page, ~s|() => { window.frame = document.querySelector("#stage canvas").toDataURL(); }|)
    Page.wait_for_function!(page, ~s|() => document.querySelector("#stage canvas").toDataURL() !== window.frame|)
  end

  @doc "The canvas inside `locator` as a data URL."
  def frame(locator), do: locator |> Locator.locator("canvas") |> Locator.evaluate!("canvas => canvas.toDataURL()")

  @doc "The sound state of the asobi player."
  def sound(page), do: Page.evaluate!(page, "() => window.AsobiPlayer._internals.sound()")

  @doc "Checks that the page does not scroll sideways."
  def assert_no_overflow(page, message \\ "The page scrolls sideways") do
    ExUnit.Assertions.assert(Page.evaluate!(page, "() => document.body.scrollWidth <= innerWidth"), message)
  end

  @doc "Asserts that two values from the BEAM and the browser match. V8 can differ in the last bits of sin and cos."
  def assert_close(actual, expected) when is_number(expected) do
    ExUnit.Assertions.assert(
      is_number(actual) and abs(actual - expected) < 1.0e-12,
      "#{inspect(actual)} ≠ #{inspect(expected)}"
    )
  end

  def assert_close(actual, expected) when is_map(expected) do
    ExUnit.Assertions.assert(is_map(actual), "#{inspect(actual)} is not an object")
    ExUnit.Assertions.assert(Enum.sort(Map.keys(actual)) == Enum.sort(Map.keys(expected)))
    Enum.each(expected, fn {key, value} -> assert_close(actual[key], value) end)
  end

  def assert_close(actual, expected) when is_list(expected) do
    ExUnit.Assertions.assert(
      is_list(actual) and length(actual) == length(expected),
      "#{inspect(actual)} ≠ #{inspect(expected)}"
    )

    actual |> Enum.zip(expected) |> Enum.each(fn {a, e} -> assert_close(a, e) end)
  end

  def assert_close(actual, expected), do: ExUnit.Assertions.assert(actual == expected)

  @doc "The source of a bundled example."
  def example_source(group, id) do
    "../../priv/examples/#{group}/#{id}.exs" |> Path.expand(__DIR__) |> File.read!() |> String.trim_trailing()
  end

  @doc "The documentation snippets bundled by `mix floret.build`."
  def doc_examples do
    "../../priv/doc_examples.json" |> Path.expand(__DIR__) |> File.read!() |> JSON.decode!()
  end
end
