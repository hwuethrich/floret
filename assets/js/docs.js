import "../css/docs.css";
import "../vendor/asobi/check.js";
import "../vendor/asobi/paint.js";
import "../vendor/asobi/player.js";
import { bindPointer, playback, preparePreview } from "./player/preview.js";

function slider(spec, positions, redraw) {
  const label = document.createElement("label");
  const range = document.createElement("input");
  const { name, min, max, step } = spec;
  Object.assign(range, { type: "range", name, min, max, step, value: spec.default });
  const read = () => positions.set(name, (range.valueAsNumber - min) / (max - min));
  read();
  range.oninput = () => {
    read();
    redraw();
  };
  label.append(name, range);
  return label;
}

// Hit testing, sound synthesis and audio analysis belong to the same player
// as the playground. Only keep it mounted while the example is in view.
let stopLoop;
document.addEventListener("visibilitychange", () => {
  if (document.hidden) stopLoop?.();
});

function mountPlayer(element, reel, image) {
  const stage = document.createElement("div");
  stage.className = "floret-stage";
  stage.setAttribute("aria-label", image.alt);
  stage.setAttribute("role", "img");
  image.replaceWith(stage);
  stage.append(image);
  let player, button;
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
    if (stopLoop === stop) stopLoop = null;
    if (button) button.textContent = "Play loop";
  }

  if (reel.song) {
    button = document.createElement("button");
    button.type = "button";
    button.textContent = "Play loop";
    button.onclick = () => {
      if (player) return stop();
      stopLoop?.();
      start();
      stopLoop = stop;
      button.textContent = "Stop loop";
      // Forward the button gesture to Asobi's audio unlock handler.
      stage.querySelector(".asobi-root").dispatchEvent(new PointerEvent("pointerdown"));
    };
    element.append(button);
  }
  const visibility = new IntersectionObserver(entries => {
    if (!entries.at(-1).isIntersecting) stop();
    else if (!reel.song && !player) start();
  });
  visibility.observe(element);
}

function mount(element) {
  const reel = JSON.parse(element.dataset.reel);
  const image = element.querySelector("img");
  if (reel.song) return mountPlayer(element, reel, image);

  const canvas = document.createElement("canvas");
  canvas.width = 720;
  canvas.height = 420;
  canvas.setAttribute("aria-label", image.alt);
  canvas.setAttribute("role", "img");
  element.append(canvas);

  const { draw, moving, reacts } = preparePreview(element, reel);
  if (reacts.some(r => r.turn === "click" || r.turn === "hover")) {
    canvas.remove();
    return mountPlayer(element, reel, image);
  }
  const positions = new Map();
  const pointer = { mouse_x: 0.5, mouse_y: 0.5 };
  let time = 0;
  function paint(seconds = time) {
    time = seconds;
    draw(time, signal => signal.slider ? positions.get(signal.slider) : pointer[signal.from]);
  }
  if (reacts.some(r => r.from in pointer)) {
    canvas.tabIndex = 0;
    bindPointer(canvas, pointer, paint);
  }
  for (const spec of Object.values(JSON.parse(element.dataset.sliders))) {
    element.append(slider(spec, positions, paint));
  }
  if (moving) {
    const button = document.createElement("button");
    button.type = "button";
    element.append(button);
    playback(element, button, paint);
  } else {
    paint();
  }
  image.remove();
}

// Keep the SVG until the reader approaches the example. Playback handles
// pausing and resuming the mounted canvas as it enters and leaves the viewport.
const observer = new IntersectionObserver(entries => {
  for (const { target, isIntersecting } of entries) {
    if (!isIntersecting) continue;
    observer.unobserve(target);
    mount(target);
  }
}, { rootMargin: "400px" });

for (const element of document.querySelectorAll(".floret-preview[data-reel]")) {
  observer.observe(element);
}
