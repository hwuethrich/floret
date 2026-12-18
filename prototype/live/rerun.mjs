// Runs the same heavy sketch repeatedly, as a slider drag does, without any live simulation.
import { chromium } from "playwright-core";
import { readFileSync } from "node:fs";
const [file, times = "8"] = process.argv.slice(2);
const browser = await chromium.launch({ channel: "chrome", headless: true });
const page = await browser.newPage({ viewport: { width: 1400, height: 900 } });
page.on("console", m => m.type() === "error" && console.error("console:", m.text().slice(0, 160)));
await page.goto("http://127.0.0.1:4100/playground/");
await page.waitForFunction(() => document.querySelector("#stage.loaded"), null, { timeout: 60000 });
const box = page.getByRole("textbox", { name: "Elixir code" });
const src = readFileSync(file, "utf8");
for (let i = 0; i < +times; i++) {
  await page.evaluate(() => { window.bench = undefined; });
  await box.fill(src + `\n# run ${i}`); await box.press("Control+Enter");
  const r = await page.waitForFunction(() => window.bench ?? (document.querySelector("#error:not([hidden])")?.textContent || null), null, { timeout: 60000 }).then(h => h.jsonValue()).catch(e => "timeout");
  console.log("run", i, r);
}
await browser.close();
