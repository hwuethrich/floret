// Measures live simulations end to end in Chrome: BEAM step/view/compile, the
// round trip through LocalLiveView, asobi update and paint, and the page's frame rate.
import { chromium } from "playwright-core";
const cases = JSON.parse(process.argv[2] ?? "[[40,30],[200,30],[1000,30],[3000,30],[40,60],[200,60],[1000,60]]");
const shapes = { dot: "circle(3) |> colored(:gold)", glow: "petal(8, 4) |> colored([:gold, :coral]) |> glowing(3)" };
const sketch = (n, fps, kind = "dot", transport = "live_view") => `import Floret
n = ${n}
flies = for i <- 1..n, do: %{pos: {rem(i * 37, 300) - 150, rem(i * 53, 200) - 100}, speed: rem(i, 7) / 7 + 0.3}
seek = fn flies, %{dt: dt, mouse: mouse} ->
  {mx, my} = mouse || {0, 0}
  for %{pos: {x, y}, speed: s} = fly <- flies do
    %{fly | pos: {x + (mx - x) * dt * s, y + (my - y) * dt * s}}
  end
end
flies
|> simulate(seek, fn flies ->
  for %{pos: {x, y}} <- flies, do: ${shapes[kind]} |> move(x, y)
end, live: true, fps: ${fps}, transport: :${transport})
|> show(size: {320, 200})`;

const pct = (a, p) => { const s = [...a].sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(p * s.length))]; };
const browser = await chromium.launch({ channel: "chrome", headless: true });
const page = await browser.newPage({ viewport: { width: 1400, height: 900 } });
page.on("pageerror", e => console.error("pageerror:", e.message));
page.on("console", m => console.error("console:", m.type(), m.text().slice(0, 300)));
await page.addInitScript(() => {
  window.simMeasureBytes = true;
  window.paintLog = [];
  const patch = () => {
    if (!window.AsobiPaint || window.AsobiPaint.patched) return;
    const prepare = window.AsobiPaint.prepare;
    window.AsobiPaint.prepare = reel => {
      const pic = prepare(reel), draw = pic.draw.bind(pic);
      pic.draw = (...args) => { const s = performance.now(); const r = draw(...args); window.paintLog.push(performance.now() - s); return r; };
      return pic;
    };
    window.AsobiPaint.patched = true;
  };
  const timer = setInterval(() => { patch(); if (window.AsobiPaint?.patched) clearInterval(timer); }, 10);
});
await page.goto("http://127.0.0.1:4100/playground/");
const source = page.getByRole("textbox", { name: "Elixir code" });
await page.waitForFunction(() => document.querySelector("#stage.loaded"), null, { timeout: 60000 });
const box = await page.locator("#stage").boundingBox();

const rows = [];
for (const [n, fps, kind = "dot", transport = "live_view"] of cases) {
  console.error("case", n, fps, kind, new Date().toISOString());
  await source.fill(sketch(n, fps, kind, transport));
  await source.press("Control+Enter");
  try {
    await page.waitForFunction(() => window.simLog?.length > 5 || !document.querySelector("#error").hidden, null, { timeout: 20000 });
  } catch (e) {
    console.error("STUCK", await page.evaluate(() => ({ log: window.simLog?.length, status: document.querySelector("#editor")?.outerHTML.match(/data-status="[^"]*"|aria-busy="[^"]*"/g), details: document.querySelector("#details")?.textContent, badge: document.querySelector("#sim-stats")?.textContent })));
    await page.screenshot({ path: "prototype/live/stuck.png" });
    process.exit(1);
  }
  await page.waitForTimeout(1000);
  // Sample for 5 s of page time while the pointer circles the stage.
  const sample = page.evaluate(() => new Promise(resolve => {
    window.simLog.length = 0; window.paintLog.length = 0;
    let rafs = 0, busy = 0; const start = performance.now();
    const o = new PerformanceObserver(l => l.getEntries().forEach(e => busy += e.duration)); o.observe({ type: "longtask" });
    const f = () => { rafs++; if (performance.now() - start < 5000) requestAnimationFrame(f); else { o.disconnect(); resolve({ log: [...window.simLog], paint: [...window.paintLog], rafs, busy, ms: performance.now() - start }); } };
    requestAnimationFrame(f);
  }));
  for (let i = 0; i < 50; i++) {
    const a = i / 8;
    await page.mouse.move(box.x + box.width * (0.5 + 0.3 * Math.cos(a)), box.y + box.height * (0.5 + 0.3 * Math.sin(a)));
    await page.waitForTimeout(80);
  }
  const { log, paint, rafs, busy, ms } = await sample;
  const err = await page.locator("#error").evaluate(e => e.hidden ? null : e.textContent);
  if (!log.length) { rows.push({ n, kind, target: fps, frames: 0, error: err }); console.log(JSON.stringify(rows.at(-1))); continue; }
  const col = k => log.map(e => e[k]).filter(v => v != null);
  const beam = log.map(e => (e.step_us + e.view_us + e.compile_us) / 1000);
  const rtt = col("rtt_us").map(v => v / 1000);
  rows.push({
    n, kind, tr: transport, target: fps, frames: log.length, fps: +(log.length / (ms / 1000)).toFixed(1),
    step: +pct(col("step_us"), 0.5).toFixed(0) / 1000, view: pct(col("view_us"), 0.5) / 1000, compile: pct(col("compile_us"), 0.5) / 1000,
    beam_p50: +pct(beam, 0.5).toFixed(2), beam_p95: +pct(beam, 0.95).toFixed(2),
    rtt_p50: +pct(rtt, 0.5).toFixed(2), enc_p50: +((pct(col("encode_us"), 0.5) ?? 0) / 1000).toFixed(2), interval_p50: +pct(log.slice(1).map((e, i) => e.at - log[i].at), 0.5).toFixed(1), rtt_p95: +pct(rtt, 0.95).toFixed(2),
    update_p50: +pct(col("update_ms"), 0.5).toFixed(2), paint_p50: +pct(paint, 0.5).toFixed(2),
    kb: Math.round(pct(col("bytes"), 0.5) / 1024), rAF: +(rafs / (ms / 1000)).toFixed(0), longtask_ms: Math.round(busy), error: err
  });
  console.log(JSON.stringify(rows.at(-1)));
}
console.table(rows);
await browser.close();
