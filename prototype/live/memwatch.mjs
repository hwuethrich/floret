import { chromium } from "playwright-core";
const [n = "3000", secs = "15", transport = "live_view"] = process.argv.slice(2);
const browser = await chromium.launch({ channel: "chrome", headless: true });
const page = await browser.newPage({ viewport: { width: 1400, height: 900 } });
page.on("console", m => m.type() === "error" && console.error("console:", m.text().slice(0, 200)));
await page.goto("http://127.0.0.1:4100/playground/");
await page.waitForFunction(() => document.querySelector("#stage.loaded"), null, { timeout: 60000 });
const src = `import Floret
flies = for i <- 1..${n}, do: {rem(i * 37, 300) - 150, rem(i * 53, 200) - 100}
flies |> simulate(fn f, %{t: t} -> Enum.map(f, fn {x, y} -> {x + :math.sin(t + y), y} end) end, fn f -> for {x, y} <- f, do: circle(3) |> colored(:gold) |> move(x, y) end, live: true, transport: :${transport}) |> show(size: {320, 200})`;
const box = page.getByRole("textbox", { name: "Elixir code" });
await box.fill(src); await box.press("Control+Enter");
for (let i = 0; i < +secs; i++) {
  await page.waitForTimeout(1000);
  const e = await page.evaluate(() => window.simLog?.at(-1));
  const ua = await page.evaluate(async () => {
    try {
      const m = await performance.measureUserAgentSpecificMemory();
      const by = {};
      for (const b of m.breakdown) for (const a of b.attribution) { const k = a.scope + (a.url ? ":" + a.url.split("/").pop() : ""); by[k] = (by[k] || 0) + b.bytes; }
      return { total_mb: Math.round(m.bytes / 1048576), by: Object.fromEntries(Object.entries(by).map(([k, v]) => [k, Math.round(v / 1048576)])) };
    } catch (e) { return String(e); }
  });

  console.log(i + 1, "s", e && JSON.stringify({ frame: e.frame, vm_mb: e.vm_mb, rtt: e.rtt_us, enc: e.encode_us, parse: e.parse_ms?.toFixed(1), sim_kb: e.sim_kb, owner_kb: e.owner_kb, owner_queue: e.owner_queue }));
}
await browser.close();
