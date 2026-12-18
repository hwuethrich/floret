import { chromium } from "playwright-core";
const [n = "10000", transport = "none", secs = "12", memory = "default"] = process.argv.slice(2);
const browser = await chromium.launch({ channel: "chrome", headless: true });
const page = await browser.newPage({ viewport: { width: 1400, height: 900 } });
page.on("console", m => m.type() === "error" && console.error("console:", m.text().slice(0, 200)));
await page.goto("http://127.0.0.1:4100/playground/");
await page.waitForFunction(() => document.querySelector("#stage.loaded"), null, { timeout: 60000 });
// The view reports progress through the first frame's text only; count frames in Elixir and expose via Popcorn.JS every 20 frames.
const src = `import Floret
flies = for i <- 1..${n}, do: {rem(i * 37, 300) - 150, rem(i * 53, 200) - 100}
step = fn f, %{t: t, frame: k} ->
  if rem(k, 20) == 0, do: Popcorn.JS.run("({k, mb}) => { window.noneFrame = k; window.noneMb = mb; }", %{k: k, mb: div(:erlang.memory(:total), 1_048_576)})
  Enum.map(f, fn {x, y} -> {x + :math.sin(t + y), y} end)
end
flies |> simulate(step, fn f -> for {x, y} <- f, do: circle(3) |> colored(:gold) |> move(x, y) end, live: true, transport: :${transport}, memory: :${memory}) |> show(size: {320, 200})`;
const box = page.getByRole("textbox", { name: "Elixir code" });
await box.fill(src); await box.press("Control+Enter");
for (let i = 0; i < +secs; i += 2) {
  await page.waitForTimeout(2000);
  console.log(i + 2, "s", JSON.stringify(await page.evaluate(() => ({ frame: window.noneFrame, mb: window.noneMb, err: document.querySelector("#error").hidden ? null : document.querySelector("#error").textContent }))));
}
await browser.close();
