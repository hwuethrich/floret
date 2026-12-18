import groove from "../../audio/groove.mp3";
import { liveInput, liveStats } from "./live.js";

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
    controls: false, keys: false, code: false, sound: true,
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

  stop.onclick = stopAudio;
  let previous, lastRevision, downloadUrl;
  const input = liveInput(preview, stage);
  const stats = liveStats(preview);

  // LiveView owns the label and filename. Blob URLs belong to this player.
  function sync() {
    if (preview.dataset.active !== "true") stopAudio();
    if (downloadUrl) download.href = downloadUrl;
    else download.removeAttribute("href");
  }

  // PROTOTYPE: one frame of a live simulation. update() checks the reel
  // itself, so skip the slider bookkeeping and the separate check in present().
  function frame_(payload) { return frame(payload); }
  function frame({ frame, reel, stats: beam, stop: stopped }) {
    if (stopped) {
      window.floretSimFrame = null;
      input.stop();
      stats.stop();
      return null;
    }
    const start = performance.now();
    if (player.update(reel) !== reel) throw new Error("asobi could not display this frame.");
    const update_ms = performance.now() - start;
    stats.record({ frame, ...beam, update_ms, bytes: window.simMeasureBytes ? JSON.stringify(reel).length : undefined });
    return { frame, update_ms, ...input.take() };
  }

  function present({ reel, file, interactive, revision, live }) {
    if (live) input.start(reel.view);
    else input.stop();
    // PROTOTYPE: transport: :direct calls this through Popcorn.JS.run and takes the input as its answer.
    window.floretSimFrame = live ? (frame, json, beam) => {
      if (!window.floretSimFrame) return null;
      const start = performance.now();
      const reel = JSON.parse(json);
      const parse_ms = performance.now() - start;
      const ack = frame_({ frame, reel, stats: { ...beam, parse_ms } });
      return ack;
    } : null;
    const checked = window.AsobiCheck.reel(reel);
    if (lastRevision !== revision) stopAudio();
    const [kind, word] = checked.scene;
    const loop = interactive && kind === "word" && !word.delay;
    if (loop && previous && previous.revision === revision && previous.is === word.is) {
      const delay = loopDelay(player, previous, word.every);
      if (delay) word.delay = delay;
    }
    if (player.update(checked) !== checked) throw new Error("asobi could not display this reel.");
    lastRevision = revision;
    previous = loop ? { revision, is: word.is, every: word.every, delay: word.delay || 0 } : null;
    if (downloadUrl) URL.revokeObjectURL(downloadUrl);
    downloadUrl = file ? URL.createObjectURL(new Blob([file.data], { type: file.mime })) : null;
    // A second export with identical metadata may not trigger a DOM patch.
    sync();
    stage.classList.add("loaded");
  }

  return {
    present,
    frame,
    sync,
    destroy() {
      input.destroy();
      stop.onclick = null;
      stopAudio();
      if (downloadUrl) URL.revokeObjectURL(downloadUrl);
      player.destroy();
      preload.abort();
      if (songs.has(track)) URL.revokeObjectURL(songs.get(track));
    }
  };
}
