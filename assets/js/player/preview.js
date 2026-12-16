export function preparePreview(element, reel = JSON.parse(element.dataset.reel)) {
  const checked = window.AsobiCheck.reel(reel);
  const picture = window.AsobiPaint.prepare(checked);
  const canvas = element.querySelector("canvas");
  const context = canvas.getContext("2d");
  const draw = (seconds, read, screen) => {
    const options = { t: seconds, drive: read && picture.reacts.map(read), grain: true };
    if (screen) screen.paint(context, canvas.width, canvas.height, picture, options, checked, true, true);
    else picture.draw(context, canvas.width, canvas.height, options);
  };
  return { draw, moving: picture.moving, reacts: picture.reacts };
}

const arrows = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] };

// Only the focused picture owns the arrow keys. Letterboxing is outside its view.
export function bindPointer(canvas, pointer, redraw) {
  const clamp = n => Math.min(1, Math.max(0, n));
  canvas.onpointerdown = canvas.onpointermove = event => {
    const box = canvas.getBoundingClientRect();
    const scale = Math.min(box.width / canvas.width, box.height / canvas.height);
    pointer.mouse_x = clamp(0.5 + (event.clientX - box.left - box.width / 2) / (canvas.width * scale));
    pointer.mouse_y = clamp(0.5 + (event.clientY - box.top - box.height / 2) / (canvas.height * scale));
    redraw();
  };
  canvas.onkeydown = event => {
    const delta = arrows[event.key];
    if (!delta) return;
    event.preventDefault();
    pointer.mouse_x = clamp(pointer.mouse_x + delta[0] / 10);
    pointer.mouse_y = clamp(pointer.mouse_y + delta[1] / 10);
    redraw();
  };
}

// Visited pages stay mounted. Count only time spent playing in a visible preview.
export function playback(element, button, draw) {
  const label = button.querySelector("[data-playback-label]") ?? button;
  const reduced = matchMedia("(prefers-reduced-motion: reduce)");
  let playing = !reduced.matches;
  let visible = false;
  let elapsed = 0;
  let last;
  let frame;

  function tick(now) {
    if (last !== undefined) elapsed += (now - last) / 1000;
    last = now;
    draw(elapsed);
    frame = requestAnimationFrame(tick);
  }

  function sync() {
    cancelAnimationFrame(frame);
    last = undefined;
    button.toggleAttribute("data-playing", playing);
    button.title = playing ? "Pause" : "Play";
    label.textContent = button.title;
    if (playing && visible && !document.hidden) frame = requestAnimationFrame(tick);
  }

  function setPlaying(value) {
    playing = value;
    sync();
  }

  const pause = () => setPlaying(false);
  button.onclick = () => setPlaying(!playing);
  const observer = new IntersectionObserver(([entry]) => {
    visible = entry.isIntersecting;
    sync();
  });
  observer.observe(element);
  document.addEventListener("visibilitychange", sync);
  reduced.addEventListener("change", pause);
  draw(0);
  sync();

  return {
    get playing() { return playing; },
    pause,
    autoplay() { setPlaying(!reduced.matches); },
    restart(next) {
      draw = next;
      elapsed = 0;
      draw(0);
      sync();
    },
    destroy() {
      observer.disconnect();
      document.removeEventListener("visibilitychange", sync);
      reduced.removeEventListener("change", pause);
      cancelAnimationFrame(frame);
    }
  };
}
