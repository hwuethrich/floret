import { highlight } from "./highlight.js";

export const CodeExample = {
  mounted() {
    this.colorize();
    this.el.querySelector(".copy-example").onclick = async event => {
      const status = event.currentTarget.querySelector("[role=status]");
      const code = this.el.querySelector("pre code");
      try {
        await navigator.clipboard.writeText(code.textContent);
        status.textContent = "Copied";
      } catch {
        // Browsers can deny clipboard access. Leave the code selected for manual copying.
        window.getSelection().selectAllChildren(code);
        status.textContent = "Code selected";
      }
      clearTimeout(this.feedback);
      this.feedback = setTimeout(() => { status.textContent = ""; }, 1800);
    };
  },

  updated() { this.colorize(); },

  colorize() {
    // Keep the LiveComponent's live <mark> intact.
    const code = this.el.querySelector("pre code");
    for (const node of Array.from(code.childNodes)) {
      if (node.nodeType === Node.TEXT_NODE) node.replaceWith(highlight(node.data).fragment);
    }
  },

  destroyed() { clearTimeout(this.feedback); }
};

// Visited pages stay mounted when the playground opens. Run each preview's
// clock only while its canvas is visible.
export const MotionPreview = {
  mounted() {
    const reel = window.AsobiCheck.reel(JSON.parse(this.el.dataset.reel));
    const picture = window.AsobiPaint.prepare(reel);
    const canvas = this.el.querySelector("canvas");
    const context = canvas.getContext("2d");
    const button = this.el.querySelector("button");
    let playing = !matchMedia("(prefers-reduced-motion: reduce)").matches;
    let visible = false;
    let elapsed = 0;
    let last;

    const draw = () => picture.draw(context, canvas.width, canvas.height, { t: elapsed });
    const tick = now => {
      if (last !== undefined) elapsed += (now - last) / 1000;
      last = now;
      draw();
      this.frame = requestAnimationFrame(tick);
    };
    const sync = () => {
      cancelAnimationFrame(this.frame);
      last = undefined;
      button.textContent = playing ? "Pause" : "Play";
      button.title = button.textContent;
      if (playing && visible) this.frame = requestAnimationFrame(tick);
    };

    button.onclick = () => {
      playing = !playing;
      sync();
    };
    this.observer = new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting;
      sync();
    });
    this.observer.observe(canvas);
    draw();
    sync();
  },

  destroyed() {
    this.observer.disconnect();
    cancelAnimationFrame(this.frame);
  }
};
