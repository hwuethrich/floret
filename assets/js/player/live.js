// Input for a running simulation (Floret.Simulation.Runner). The BEAM sends
// one frame at a time. Each acknowledgement carries the input gathered since
// the previous one, so input costs no extra messages.
export function liveInput(preview, stage) {
  let reelView = null;
  let pointer = null;
  let down = false;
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
    if (x < vx || x > vx + vw || y < vy || y > vy + vh) return null;
    return [Math.round(x * 100) / 100, Math.round(y * 100) / 100];
  }

  // Letters arrive the same with or without Shift.
  const keyName = key => (key.length === 1 ? key.toLowerCase() : key);

  function pointermove(event) {
    if (on) pointer = toScene(event);
  }
  function pointerleave() {
    pointer = null;
    down = false;
  }
  function pointerdown(event) {
    if (!on) return;
    stage.focus({ preventScroll: true });
    pointer = toScene(event);
    if (!pointer) return;
    down = true;
    clicks.push(pointer);
  }
  function pointerup() {
    down = false;
  }
  function keydown(event) {
    if (!on || event.ctrlKey || event.metaKey || event.altKey || event.isComposing) return;
    if (!preview.contains(event.target) || event.target.closest("button, input, select")) return;
    // Leave Tab and Escape to the page so focus can move on.
    if (event.key === "Tab" || event.key === "Escape") return;
    event.preventDefault();
    const key = keyName(event.key);
    if (!event.repeat) pressed.push(key);
    keys.add(key);
  }
  function keyup(event) {
    keys.delete(keyName(event.key));
  }
  function blur() {
    keys.clear();
    down = false;
  }

  stage.addEventListener("pointermove", pointermove);
  stage.addEventListener("pointerleave", pointerleave);
  stage.addEventListener("pointerdown", pointerdown);
  window.addEventListener("pointerup", pointerup);
  window.addEventListener("pointercancel", pointerup);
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
      pointer = null;
      down = false;
      keys.clear();
      clicks = [];
      pressed = [];
      stage.removeAttribute("tabindex");
    },
    // What the BEAM has not seen yet.
    take() {
      const events = { pointer, down, keys: [...keys], pressed, clicks };
      pressed = [];
      clicks = [];
      return events;
    },
    destroy() {
      stage.removeEventListener("pointermove", pointermove);
      stage.removeEventListener("pointerleave", pointerleave);
      stage.removeEventListener("pointerdown", pointerdown);
      window.removeEventListener("pointerup", pointerup);
      window.removeEventListener("pointercancel", pointerup);
      preview.removeEventListener("keydown", keydown);
      window.removeEventListener("keyup", keyup);
      window.removeEventListener("blur", blur);
    }
  };
}

// Frame rate and step time of a running simulation, averaged over the last
// second. The step time covers the BEAM's step, view and reel. Painting
// happens later in asobi's own animation frame, so it is not measured here.
export function liveStats(element) {
  let recent = [];
  let shown = 0;

  return {
    frame({ ms, fps }) {
      const now = performance.now();
      recent.push({ at: now, ms });
      while (recent[0].at < now - 1000) recent.shift();
      if (now - shown < 250 || recent.length < 2) return;
      shown = now;
      const rate = ((recent.length - 1) * 1000) / (now - recent[0].at);
      const step = recent.reduce((sum, entry) => sum + entry.ms, 0) / recent.length;
      element.textContent = `${Math.round(rate)}/${fps} fps · step ${step.toFixed(1)} ms`;
    },
    clear() {
      recent = [];
      shown = 0;
      element.textContent = "";
    }
  };
}

// What the player hears of a simulation's song, for `input.music`. asobi
// measures the song only while the picture follows it, so Floret.Simulation
// adds an invisible part that does. Beats arrive as a running count.
export function heardMusic() {
  let beats = null;

  return {
    take() {
      const music = window.AsobiPlayer._internals.sound().music;
      const beat = beats !== null && music.beats > beats;
      beats = music.beats;
      const { volume, low, mid, high, pitch } = music;
      return { volume, low, mid, high, pitch, beat };
    },
    reset() {
      beats = null;
    }
  };
}
