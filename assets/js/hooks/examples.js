import { highlight } from "../editor/highlight.js";
import { playback, preparePreview } from "../player/preview.js";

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
    // Keep the homepage’s interactive values intact.
    const code = this.el.querySelector("pre code");
    for (const node of Array.from(code.childNodes)) {
      if (node.nodeType === Node.TEXT_NODE) node.replaceWith(highlight(node.data).fragment);
    }
  },

  destroyed() { clearTimeout(this.feedback); }
};

export const MotionPreview = {
  mounted() {
    const reel = JSON.parse(this.el.dataset.reel);
    // A sketch narrower or wider than the card is letterboxed. Fill the rest
    // with its background so the card keeps its rounded corners.
    if (Array.isArray(reel.background)) {
      const [r, g, b, a] = reel.background;
      this.el.querySelector("canvas").style.backgroundColor = `rgb(${r} ${g} ${b} / ${a})`;
    }
    const preview = preparePreview(this.el, reel);
    const button = this.el.querySelector("button");
    // A still picture has nothing to play.
    if (!preview.moving) button.style.display = "none";
    this.player = playback(this.el, button, preview.draw);
  },

  destroyed() { this.player.destroy(); }
};
