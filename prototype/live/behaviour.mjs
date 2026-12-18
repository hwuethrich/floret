// Functional checks of the live prototype: errors, time limit, keys, clicks, stopping.
import { chromium } from "playwright-core";
const browser = await chromium.launch({ channel: "chrome", headless: true });
const page = await browser.newPage({ viewport: { width: 1400, height: 900 } });
page.on("pageerror", e => console.error("pageerror:", e.message));
await page.goto("http://127.0.0.1:4100/playground/");
await page.waitForFunction(() => document.querySelector("#stage.loaded"), null, { timeout: 60000 });
const box = page.getByRole("textbox", { name: "Elixir code" });
const errorText = () => page.locator("#error").evaluate(e => e.hidden ? null : e.textContent);
const run = async src => { await page.evaluate(() => { window.simLog = []; }); await box.fill(src); await box.press("Control+Enter"); };
const last = () => page.evaluate(() => window.simLog.at(-1)?.frame ?? 0);

// 1. An exception in step at frame 20 reports the sketch line and stops the frames.
await run(`import Floret
step = fn k, _ ->
  if k == 20, do: raise "boom at #{k}"
  k + 1
end
0 |> simulate(step, fn k -> text("#{k}") end, live: true)`);
await page.waitForTimeout(2500);
const f1 = await last(); await page.waitForTimeout(500);
console.log("1 error:", JSON.stringify(await errorText()), "frames stopped:", f1 === await last(), "at", f1);

// 2. A step that never returns is stopped by the 1 s limit.
await run(`import Floret
step = fn k, _ -> if k == 10, do: Stream.repeatedly(fn -> 1 end) |> Enum.to_list(), else: k + 1 end
0 |> simulate(step, fn k -> text("#{k}") end, live: true)`);
await page.waitForTimeout(3000);
console.log("2 timeout:", JSON.stringify(await errorText()), "frame", await last());

// 3. Keys and clicks reach the step, in drawing units.
await run(`import Floret
step = fn s, %{keys: keys, pressed: pressed, clicks: clicks, mouse: mouse} ->
  if pressed != [] or clicks != [], do: Popcorn.JS.run("({e}) => { (window.seen ||= []).push(e); }", %{e: inspect({MapSet.to_list(keys), pressed, clicks, mouse})})
  s
end
:ok |> simulate(step, fn _ -> rect(320, 200) |> colored(:navy) end, live: true) |> show(size: {320, 200})`);
await page.waitForTimeout(1000);
const stage = await page.locator("#stage").boundingBox();
// The view is 320×200 centered on the origin and fitted into the stage. Click its center and top-left quarter.
await page.mouse.click(stage.x + stage.width / 2, stage.y + stage.height / 2);
await page.waitForTimeout(300);
await page.keyboard.down("ArrowLeft"); await page.waitForTimeout(300); await page.keyboard.press("a"); await page.keyboard.up("ArrowLeft");
await page.waitForTimeout(500);
console.log("3 input:", JSON.stringify(await page.evaluate(() => window.seen)));
console.log("3 editor still has focus elsewhere?", await page.evaluate(() => document.activeElement?.id || document.activeElement?.tagName));

// 4. A new Run stops the old simulation: frame counter restarts.
await run(`import Floret
0 |> simulate(fn k, _ -> k + 1 end, fn k -> text("#{k}") end, live: true)`);
await page.waitForTimeout(1000);
const a = await last();
await run(`import Floret
circle(10)`);
await page.waitForTimeout(1500);
const b = await page.evaluate(() => window.simLog.length);
console.log("4 frames after switching to a still:", b, "(was running, last frame", a + ")");
await browser.close();
