import "../css/docs.css";
import "../vendor/asobi/check.js";
import "../vendor/asobi/paint.js";
import "../vendor/asobi/screen.js";
import "../vendor/asobi/player.js";
import { bindKeys } from "./player/keyboard.js";
import { listen } from "./player/microphone.js";
import { bindPointer, playback, preparePreview } from "./player/preview.js";

// ExDoc swaps #main on chapter and API navigation without reloading the page.
const cleanup = [];

function slider(spec, change) {
  const label = document.createElement("label");
  const range = document.createElement("input");
  const { name, min, max, step } = spec;
  Object.assign(range, { type: "range", name, min, max, step, value: spec.default });
  range.setAttribute("aria-label", name);
  const value = document.createElement("span");
  value.textContent = range.value;
  range.oninput = () => {
    value.textContent = range.value;
    change(range.valueAsNumber);
  };
  label.append(name, range, value);
  return label;
}

function keyboard(element, canvas, reacts, redraw) {
  const controls = document.createElement("div");
  controls.className = "floret-keys";
  const shortcuts = new Set();
  for (const { key, toggle } of reacts) {
    if (!key) continue;
    const label = key.length === 1 ? key.toUpperCase() : key;
    if (shortcuts.has(label)) continue;
    shortcuts.add(label);
    const button = document.createElement("button");
    button.type = "button";
    button.textContent = label;
    button.dataset.key = key;
    button.setAttribute("aria-keyshortcuts", label);
    if (toggle) button.setAttribute("aria-pressed", "false");
    controls.append(button);
  }
  canvas.tabIndex = 0;
  canvas.setAttribute("aria-keyshortcuts", [...shortcuts].join(" "));
  element.append(controls);
  return bindKeys(element, reacts, redraw);
}

// A preview never resumes audio on its own, even after a tab or scroll change.
let activeAudio;
document.addEventListener("visibilitychange", () => {
  if (document.hidden) activeAudio?.abort();
});
window.addEventListener("pagehide", () => activeAudio?.abort());

function audioControl(element, idle, playing, start) {
  const button = document.createElement("button");
  button.type = "button";
  button.textContent = idle;
  element.append(button);

  let session;
  button.onclick = () => {
    if (session) return session.abort();
    activeAudio?.abort();
    activeAudio = session = new AbortController();
    button.textContent = playing;
    session.signal.onabort = () => {
      activeAudio = session = null;
      button.textContent = idle;
    };
    start(session);
  };
  const visibility = new IntersectionObserver(entries => {
    if (!entries.at(-1).isIntersecting) session?.abort();
  });
  visibility.observe(element);
  cleanup.push(() => visibility.disconnect());
}

function mountPlayer(element, reel, image) {
  const stage = document.createElement("div");
  stage.className = "floret-stage";
  stage.setAttribute("aria-label", image.alt);
  stage.setAttribute("role", "img");
  image.replaceWith(stage);
  stage.append(image);
  let player;
  function start() {
    image.remove();
    player = window.AsobiPlayer.mount(stage, { controls: false, keys: false, code: false });
    player.update(reel);
  }
  function stop() {
    if (!player) return;
    player.destroy();
    player = null;
    stage.append(image);
  }

  if (reel.song) {
    return audioControl(element, "Play loop", "Stop loop", session => {
      session.signal.addEventListener("abort", stop);
      start();
      // Forward the button gesture to Asobi's audio unlock handler.
      stage.querySelector(".asobi-root").dispatchEvent(new PointerEvent("pointerdown"));
    });
  }
  const visibility = new IntersectionObserver(entries => {
    if (!entries.at(-1).isIntersecting) stop();
    else if (!player) start();
  });
  visibility.observe(element);
  cleanup.push(() => {
    visibility.disconnect();
    stop();
  });
}

function screenEffects(element, read) {
  const screen = window.AsobiScreen.player(read, {}, "en", message => {
    const notice = document.createElement("span");
    notice.setAttribute("role", "status");
    notice.textContent = message;
    element.append(notice);
  });
  // The canvas keeps the last frame. Release the offscreen textures while idle.
  const visibility = new IntersectionObserver(entries => {
    if (!entries.at(-1).isIntersecting) screen.free();
  });
  visibility.observe(element);
  cleanup.push(() => {
    visibility.disconnect();
    screen.free();
  });
  return screen;
}

function mount(element) {
  const image = element.querySelector("img");
  if (element.dataset.stills) {
    const { spec, images } = JSON.parse(element.dataset.stills);
    element.append(slider(spec, n => { image.src = images[n]; }));
    return;
  }
  const reel = JSON.parse(element.dataset.reel);
  if (reel.song) return mountPlayer(element, reel, image);

  const canvas = document.createElement("canvas");
  canvas.width = 720;
  canvas.height = 420;
  canvas.setAttribute("aria-label", image.alt);
  canvas.setAttribute("role", "img");
  element.append(canvas);

  const { draw, moving, reacts } = preparePreview(element, reel);
  if (reacts.some(r => r.from === "mic")) {
    image.remove();
    draw(0);
    const status = document.createElement("span");
    status.setAttribute("role", "status");
    status.textContent = "Microphone off";
    audioControl(element, "Use microphone", "Stop microphone", session => listen(session, draw, status));
    element.append(status);
    return;
  }
  if (reacts.some(r => r.turn === "click" || r.turn === "hover")) {
    canvas.remove();
    return mountPlayer(element, reel, image);
  }
  const positions = new Map();
  const pointer = { mouse_x: 0.5, mouse_y: 0.5 };
  const keys = reacts.some(r => r.key) && keyboard(element, canvas, reacts, paint);
  if (keys) cleanup.push(() => keys.destroy());
  const screen = reel.screen && screenEffects(element, read);
  let time = 0;
  function read(signal) {
    if (signal.key) return keys.read(signal.key);
    if (signal.slider) return positions.get(signal.slider);
    return pointer[signal.from];
  }
  function paint(seconds = time) {
    time = seconds;
    draw(time, read, screen);
  }
  const inputs = reacts.concat(Object.values(reel.screen ?? {}));
  if (inputs.some(r => r.from in pointer)) {
    canvas.classList.add("pointer-canvas");
    canvas.tabIndex = 0;
    bindPointer(canvas, pointer, paint);
  }
  for (const spec of Object.values(JSON.parse(element.dataset.sliders))) {
    const set = n => positions.set(spec.name, (n - spec.min) / (spec.max - spec.min));
    set(spec.default);
    element.append(slider(spec, n => {
      set(n);
      paint();
    }));
  }
  if (moving || reel.screen?.glitch || reel.screen?.crt) {
    const button = document.createElement("button");
    button.type = "button";
    element.append(button);
    // Glitch starts with an undistorted frame. Pick a visible burst for
    // readers who start paused, without changing the timing of moving art.
    const offset = !moving && reel.screen?.glitch ? 5.5 : 0;
    const player = playback(element, button, seconds => paint(seconds + offset));
    cleanup.push(() => player.destroy());
  } else {
    paint();
  }
  image.remove();
}

// Keep the SVG until the reader approaches the example. Playback handles
// pausing and resuming the mounted canvas as it enters and leaves the viewport.
const observer = new IntersectionObserver(entries => {
  for (const { target, isIntersecting } of entries) {
    if (!isIntersecting || !target.isConnected) continue;
    observer.unobserve(target);
    mount(target);
  }
}, { rootMargin: "400px" });

let current;
window.addEventListener("exdoc:loaded", () => {
  const main = document.getElementById("main");
  if (main === current) return;
  current = main;
  activeAudio?.abort();
  observer.disconnect();
  for (const dispose of cleanup.splice(0)) dispose();
  for (const element of main.querySelectorAll(".floret-preview:is([data-reel], [data-stills])")) {
    observer.observe(element);
  }
});
