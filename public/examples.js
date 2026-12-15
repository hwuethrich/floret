import { highlight } from "./highlight.js";

export const CodeExample = {
  mounted() {
    this.colorize();
    this.el.querySelector(".copy-example").onclick = async event => {
      const status = event.currentTarget.querySelector("[role=status]");
      const code = this.el.querySelector("pre code");
      const source = this.el.dataset.source ?? code.textContent;
      try {
        await navigator.clipboard.writeText(source);
        if ((this.el.dataset.source ?? code.textContent) !== source) return;
        status.textContent = "Copied";
      } catch {
        // Browsers can deny clipboard access. Leave the code selected for manual copying.
        if ((this.el.dataset.source ?? code.textContent) !== source) return;
        window.getSelection().selectAllChildren(code);
        status.textContent = "Code selected";
      }
      clearTimeout(this.feedback);
      this.feedback = setTimeout(() => { status.textContent = ""; }, 1800);
    };
  },

  updated() {
    clearTimeout(this.feedback);
    this.el.querySelector(".copy-example [role=status]").textContent = "";
    this.colorize();
  },

  colorize() {
    // Keep the LiveComponent's live <mark> intact.
    const code = this.el.querySelector("pre code");
    for (const node of Array.from(code.childNodes)) {
      if (node.nodeType === Node.TEXT_NODE) node.replaceWith(highlight(node.data).fragment);
    }
  },

  destroyed() { clearTimeout(this.feedback); }
};

export function prepareMotion(element, reel = JSON.parse(element.dataset.reel)) {
  const picture = window.AsobiPaint.prepare(window.AsobiCheck.reel(reel));
  const canvas = element.querySelector("canvas");
  const context = canvas.getContext("2d");
  return (seconds, read) => picture.draw(context, canvas.width, canvas.height, {
    t: seconds, drive: read && picture.reacts.map(read)
  });
}

// Visited pages stay mounted. Count only time spent playing in a visible preview.
export function playback(element, button, draw) {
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
    button.textContent = playing ? "Pause" : "Play";
    button.title = button.textContent;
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

export const MotionPreview = {
  mounted() {
    this.player = playback(this.el, this.el.querySelector("button"), prepareMotion(this.el));
  },

  destroyed() { this.player.destroy(); }
};
