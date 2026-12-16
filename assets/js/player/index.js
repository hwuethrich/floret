import groove from "../../audio/groove.mp3";
import { configureKnobs } from "./knobs.js";

// asobi keeps its clock running between updates. Offset an outer loop so
// changing its period preserves its current position in the cycle.
function loopDelay(player, previous, period) {
  if (previous.every === period) return previous.delay;
  let clock;
  player.lead(message => {
    if (message.type === "clock") clock = message;
  });
  const t = clock.paused ?? (performance.timeOrigin + performance.now() - clock.origin) / 1000;
  const phase = (t - previous.delay) / previous.every;
  const offset = t - phase * period;
  return ((offset % period) + period) % period;
}

export function mountPlayer(preview) {
  const stage = preview.querySelector("#stage");
  const download = preview.querySelector("#download");
  const stop = preview.querySelector("#stop-audio");
  // Keep the full track out of the homepage bundle. Once the playground
  // has fetched it, even the first tap can play it offline.
  const track = "assets/afterglow.mp3";
  const preload = new AbortController();
  const songs = new Map([["assets/groove.mp3", groove]]);
  fetch(track, { priority: "low", signal: preload.signal })
    .then(response => response.ok ? response.blob() : null)
    .then(blob => {
      if (blob && !preload.signal.aborted) songs.set(track, URL.createObjectURL(blob));
    })
    .catch(() => {}); // Fall back to streaming from the sketch's URL on tap.

  const player = window.AsobiPlayer.mount(stage, {
    controls: false, keys: false, code: false, knobs: true, sound: true,
    song: src => songs.get(src) ?? src,
    onAudioStart(microphone) {
      stop.querySelector("#audio-label").textContent = microphone ? "Stop mic" : "Stop music";
      stop.hidden = false;
    }
  });

  function stopAudio() {
    player.stopAudio();
    stop.hidden = true;
  }

  // LiveView keeps the editor mounted while the homepage is visible.
  const page = preview.closest("#playground-page");
  const visibility = new MutationObserver(() => {
    if (page.hidden) stopAudio();
  });
  visibility.observe(page, { attributes: true, attributeFilter: ["hidden"] });
  stop.onclick = stopAudio;

  let previous, lastRevision;

  function present({ reel, file, knobs, interactive, revision }) {
    const checked = window.AsobiCheck.reel(reel);
    if (lastRevision !== revision) stopAudio();
    const [kind, word] = checked.scene;
    const loop = interactive && kind === "word" && !word.delay;
    if (loop && previous && previous.revision === revision && previous.is === word.is) {
      const delay = loopDelay(player, previous, word.every);
      if (delay) word.delay = delay;
    }
    if (player.update(checked) !== checked) throw new Error("asobi could not display this reel.");
    configureKnobs(stage, knobs, { reset: lastRevision !== revision, playground: true });
    lastRevision = revision;
    previous = loop ? { revision, is: word.is, every: word.every, delay: word.delay || 0 } : null;
    if (download.href) URL.revokeObjectURL(download.href);
    download.removeAttribute("href");
    download.hidden = !file;
    if (file) {
      download.href = URL.createObjectURL(new Blob([file.data], { type: file.mime }));
      download.download = file.name;
      download.textContent = file.mime === "text/html" ? "Download HTML" : "Download SVG";
    }
    stage.classList.add("loaded");
    const details = describe(reel, interactive);
    preview.querySelector("#details").textContent = details;
    stage.setAttribute("aria-label", details);
  }

  return {
    present,
    destroy() {
      visibility.disconnect();
      stop.onclick = null;
      stopAudio();
      if (download.href) URL.revokeObjectURL(download.href);
      player.destroy();
      preload.abort();
      if (songs.has(track)) URL.revokeObjectURL(songs.get(track));
    }
  };
}

function describe(reel, interactive) {
  let count = 0;
  const periods = new Set();
  function visit(node) {
    if (!node) return;
    switch (node[0]) {
      case "draw": count++; return;
      case "group": case "tiles": node[1].forEach(visit); return;
      case "move": visit(node[3]); return;
      case "frames":
        periods.add(node[2]);
        // A transform track shares a child. For full scenes, describe the
        // first frame so a shape is never counted once per animation frame.
        if (node[5]) visit(node[5]);
        else reel.frames[node[1]][0].forEach(visit);
        return;
      case "word": periods.add(node[1].every); break;
      case "react": interactive = true; break;
    }
    visit(node[2]);
  }
  visit(reel.scene);
  const loop = periods.size === 1 ? `${[...periods][0]}s loop` : periods.size ? "Animated" : "Still";
  const motion = interactive ? "Interactive" : loop;
  if (!count) return motion;
  const noun = count === 1 ? "shape" : "shapes";
  return `${count} ${noun} · ${motion}`;
}
