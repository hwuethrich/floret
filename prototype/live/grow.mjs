import { chromium } from "playwright-core";
const [transport = "live_view", mb = "100"] = process.argv.slice(2);
const browser = await chromium.launch({ channel: "chrome", headless: true });
const page = await browser.newPage({ viewport: { width: 1400, height: 900 } });
page.on("console", m => m.type() === "error" && console.error("console:", m.text().slice(0, 200)));
await page.goto("http://127.0.0.1:4100/playground/");
await page.waitForFunction(() => document.querySelector("#stage.loaded"), null, { timeout: 60000 });
const src = `import Floret
step = fn {k, _keep}, _input ->
  keep = if k == 60, do: :binary.copy("a", ${mb} * 1_048_576), else: nil
  {k + 1, keep && byte_size(keep)}
end
{0, nil} |> simulate(step, fn {k, size} -> text("frame #{k} #{inspect(size)} #{div(:erlang.memory(:total), 1_048_576)} MB") end, live: true, transport: :${transport}) |> show(size: {320, 200})`;
const box = page.getByRole("textbox", { name: "Elixir code" });
await box.fill(src); await box.press("Control+Enter");
for (let i = 0; i < 5; i++) {
  await page.waitForTimeout(1000);
  console.log(i + 1, "s", JSON.stringify(await page.evaluate(() => ({ frame: window.simLog?.at(-1)?.frame, vm_mb: window.simLog?.at(-1)?.vm_mb, err: document.querySelector("#error").hidden ? null : document.querySelector("#error").textContent }))));
}
await browser.close();
