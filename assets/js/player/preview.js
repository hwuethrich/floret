export function preparePreview(element, reel = JSON.parse(element.dataset.reel)) {
  const picture = window.AsobiPaint.prepare(window.AsobiCheck.reel(reel));
  const canvas = element.querySelector("canvas");
  const context = canvas.getContext("2d");
  const draw = (seconds, read) => picture.draw(context, canvas.width, canvas.height, {
    t: seconds, drive: read && picture.reacts.map(read)
  });
  return { draw, moving: picture.moving };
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
