import { highlight } from "./highlight.js";

export const CodeExample = {
  mounted() {
    this.colorize();
    this.el.querySelector(".copy-example").onclick = async event => {
      const status = event.currentTarget.querySelector("[role=status]");
      const code = this.el.querySelector("pre code");
      const source = code.textContent;
      try {
        await navigator.clipboard.writeText(source);
        if (code.textContent !== source) return;
        status.textContent = "Copied";
      } catch {
        // Browsers can deny clipboard access. Leave the code selected for manual copying.
        if (code.textContent !== source) return;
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

function prepareMotion(element) {
  const reel = window.AsobiCheck.reel(JSON.parse(element.dataset.reel));
  const picture = window.AsobiPaint.prepare(reel);
  const canvas = element.querySelector("canvas");
  const context = canvas.getContext("2d");
  return seconds => picture.draw(context, canvas.width, canvas.height, { t: seconds });
}

// Visited pages stay mounted. Count only time spent playing in a visible preview.
function playback(element, button, draw) {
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

export const LogoWalkthrough = {
  mounted() {
    const toggle = this.el.querySelector("#logo-playback");
    this.player = playback(this.el, toggle, this.step());
    this.el.addEventListener("click", event => {
      const step = event.target.closest(".logo-steps button");
      if (step?.getAttribute("phx-value-id") === "spin") this.player.autoplay();
      else if (step || event.target.closest(".copy-example")) this.player.pause();
    });
    this.el.querySelector(".logo-code").addEventListener("pointerdown", this.player.pause);
  },

  updated() {
    if (this.current !== this.el.dataset.step) this.player.restart(this.step());
  },

  step() {
    this.current = this.el.dataset.step;
    const seconds = Number(this.el.dataset.seconds);
    const active = this.el.querySelector(".logo-steps [aria-pressed=true]");
    const next = this.el.dataset.next;
    const canvas = this.el.querySelector("[data-reel]");
    const draw = canvas && prepareMotion(canvas);
    let advancing = false;

    // Keep all per-frame work in the browser. Only a step change goes to LiveView.
    return elapsed => {
      if (advancing) return;
      active.style.setProperty("--progress", Math.min(1, elapsed / seconds));
      draw?.(elapsed);
      if (elapsed >= seconds) {
        advancing = true;
        this.pushEvent("step", { id: next });
      }
    };
  },

  destroyed() { this.player.destroy(); }
};
