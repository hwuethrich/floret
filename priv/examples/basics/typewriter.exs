import Floret

# A typewriter taps out a short poem, waits, and starts a fresh page.
# Write your own lines. Try an accent or an emoji: each is one key.
poem = [
  "Hello from the BEAM.",
  "A string is a list of",
  "graphemes, so I type",
  "them one at a time. 🌸"
]

{advance, leading, seconds} = {10, 28, 13}
paper = "#f6efdf"
spot = fn col, row -> {(col - 10) * advance, (row - 1.5) * leading} end

# String.graphemes/1 splits a line into the letters you see.
# A typewriter never strikes them quite straight or evenly.
page =
  for {line, row} <- Enum.with_index(poem),
      {letter, col} <- line |> String.graphemes() |> Enum.with_index() do
    {x, y} = spot.(col, row)

    text(letter, size: 16, font: ["Courier New", "monospace"])
    |> colored(if row == 0, do: "#b0302f", else: "#2a2630")
    |> opacity(0.65 + 0.35 * noise(col, row, seed: 3))
    |> rotate(8 * noise(col, row, seed: 5) - 4)
    |> move(x, y)
  end

# Each line starts after a carriage return and types 9 letters a second.
# Strips of blank paper hide the letters still to come.
typing =
  animate([every: seconds, fps: 15], fn t ->
    now = t * seconds

    typed =
      for {line, row} <- Enum.with_index(poem) do
        count = floor((now - 0.5 - 2.6 * row) * 9) + 1
        {row, count |> max(0) |> min(String.length(line))}
      end

    blanks =
      for {row, count} <- typed do
        {x, y} = spot.(count - 0.6, row)
        width = 125 - x
        rect(width, leading + 2) |> colored(paper) |> move(x + width / 2, y)
      end

    # The cursor waits after the last letter and blinks.
    {row, count} = typed |> Enum.filter(fn {_, count} -> count > 0 end) |> List.last({0, 0})
    {x, y} = spot.(count, row)
    cursor = rect(advance - 1, 2) |> colored(:crimson) |> move(x, y + 8)
    blink = if rem(floor(now * 3), 2) == 0, do: cursor, else: nothing()

    # In the last half second the ink fades for the next page.
    fade = rect(260, 150) |> colored(paper) |> opacity(max(0, 1 - 2 * (seconds - now)))
    [blanks, blink, fade]
  end)

[rect(270, 240) |> colored(paper) |> shadowed(down: 3, blur: 6), page, typing]
|> rotate(-2)
|> show(size: {320, 180}, background: "#3c2c27")
