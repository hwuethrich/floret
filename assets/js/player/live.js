// PROTOTYPE: input and frame statistics for a live simulation (Floret.Sim).
// The BEAM sends one reel at a time. Each acknowledgement carries the input
// gathered since the previous one, so input costs no extra messages.
export function liveInput(preview, stage) {
  let reelView = null;
  let mouse = null;
  let clicks = [];
  let pressed = [];
  const keys = new Set();
  let on = false;

  // Drawing units, matching asobi's fit of the view into the stage's svg box.
  function toScene(event) {
    const svg = stage.querySelector("svg");
    if (!svg || !reelView) return null;
    const r = svg.getBoundingClientRect();
    const [vx, vy, vw, vh] = reelView;
    const s = Math.min(r.width / vw, r.height / vh);
    if (!(s > 0)) return null;
    const x = vx + (event.clientX - r.left - (r.width - vw * s) / 2) / s;
    const y = vy + (event.clientY - r.top - (r.height - vh * s) / 2) / s;
    return [Math.round(x * 100) / 100, Math.round(y * 100) / 100];
  }

  function pointermove(event) { if (on) mouse = toScene(event) ?? mouse; }
  function pointerdown(event) {
    if (!on) return;
    stage.focus({ preventScroll: true });
    const at = toScene(event);
    if (at) { mouse = at; clicks.push(at); }
  }
  function keydown(event) {
    if (!on || event.ctrlKey || event.metaKey || event.altKey || event.isComposing) return;
    if (!preview.contains(event.target) || event.target.closest("button, input")) return;
    event.preventDefault();
    if (!event.repeat) pressed.push(event.key);
    keys.add(event.key);
  }
  function keyup(event) { keys.delete(event.key); }
  function blur() { keys.clear(); }

  stage.addEventListener("pointermove", pointermove);
  stage.addEventListener("pointerdown", pointerdown);
  preview.addEventListener("keydown", keydown);
  window.addEventListener("keyup", keyup);
  window.addEventListener("blur", blur);

  return {
    start(view) {
      on = true;
      reelView = view;
      stage.tabIndex = 0;
    },
    stop() {
      on = false;
      keys.clear();
      clicks = [];
      pressed = [];
      stage.removeAttribute("tabindex");
    },
    // What the BEAM has not seen yet.
    take() {
      const events = { mouse, keys: [...keys], pressed, clicks };
      pressed = [];
      clicks = [];
      return events;
    },
    destroy() {
      stage.removeEventListener("pointermove", pointermove);
      stage.removeEventListener("pointerdown", pointerdown);
      preview.removeEventListener("keydown", keydown);
      window.removeEventListener("keyup", keyup);
      window.removeEventListener("blur", blur);
    }
  };
}

// A small overlay and window.simLog for measurements.
export function liveStats(parent) {
  const badge = document.createElement("div");
  badge.id = "sim-stats";
  badge.style.cssText =
    "position:absolute;left:12px;top:calc(var(--bar) + 8px);font:12px ui-monospace,monospace;" +
    "color:#ededfb;background:#0009;padding:2px 6px;border-radius:4px;pointer-events:none";
  badge.hidden = true;
  parent.append(badge);
  let times = [];
  window.simLog = [];

  return {
    record(entry) {
      const now = performance.now();
      times.push(now);
      while (times.length && now - times[0] > 1000) times.shift();
      window.simLog.push({ at: now, ...entry });
      if (window.simLog.length > 600) window.simLog.shift();
      const beam = (entry.step_us + entry.view_us + entry.compile_us) / 1000;
      badge.textContent = `live · ${times.length} fps · BEAM ${beam.toFixed(1)} ms · draw ${entry.update_ms.toFixed(1)} ms`;
      badge.hidden = false;
    },
    stop() {
      times = [];
      badge.hidden = true;
    }
  };
}
