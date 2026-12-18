// Runs a sketch in the real playground (BEAM on WASM) and prints window[key] once set.
// Usage: node prototype/live/run_sketch.mjs <sketch.exs> <windowKey> [timeoutMs]
import { chromium } from "playwright-core";
import { readFileSync } from "node:fs";

const [file, key = "bench", timeout = "120000"] = process.argv.slice(2);
const browser = await chromium.launch({ channel: "chrome", headless: true });
const page = await browser.newPage();
page.on("pageerror", e => console.error("pageerror:", e.message));
await page.goto("http://127.0.0.1:4100/playground/");
const source = page.getByRole("textbox", { name: "Elixir code" });
await source.waitFor();
await page.waitForFunction(() => document.querySelector("#stage.loaded"), null, { timeout: 60000 });
await source.fill(readFileSync(file, "utf8"));
await source.press("Control+Enter");
const handle = await page.waitForFunction(k => window[k] ?? (document.querySelector("#error:not([hidden])")?.textContent?.trim() || null), key, { timeout: +timeout });
console.log(await handle.jsonValue());
await browser.close();
