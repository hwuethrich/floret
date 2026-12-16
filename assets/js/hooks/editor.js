import { mountEditor } from "../editor/index.js";

// A reset can start from a playground reached via a patch from the homepage.
const recoveryKey = "floret:reset:" + new URL("../", import.meta.url).pathname;

function recover() {
  try {
    const saved = JSON.parse(sessionStorage.getItem(recoveryKey));
    sessionStorage.removeItem(recoveryKey);
    return typeof saved?.source === "string" ? saved : null;
  } catch {
    return null;
  }
}

export const Editor = {
  mounted() {
    const form = this.el;
    const source = form.querySelector("#source");
    const run = form.querySelector("#run");
    const saved = recover();
    if (saved) source.value = saved.source;

    this.controls = new AbortController();
    const { signal } = this.controls;
    const editor = mountEditor(source, signal, saved?.draft, () => this.pushEvent(form.dataset.onEdit, {}));
    this.handleEvent("editor:load", editor.loadExample);
    this.handleEvent("editor:restore", () => editor.loadExample());

    if (!/Mac|iPhone|iPad/.test(navigator.platform)) run.querySelector("kbd").textContent = "Ctrl ↵";
    document.addEventListener("keydown", event => {
      if (form.dataset.active !== "true" || event.key !== "Enter" || !(event.metaKey || event.ctrlKey)) return;
      event.preventDefault();
      if (!event.repeat && !run.disabled) form.requestSubmit(run);
    }, { signal });

    // Reset must work even when a sketch has made the VM unresponsive.
    form.querySelector("#reset").addEventListener("click", () => {
      try {
        sessionStorage.setItem(recoveryKey, JSON.stringify(editor.snapshot()));
      } catch {
        const error = form.querySelector("#error");
        error.textContent = "Cannot save your draft for reset. Copy your code before reloading.";
        error.hidden = false;
        return;
      }
      location.reload();
    }, { signal });

    this.pushEvent(form.dataset.onReady, { restored: !!saved || source.value !== source.defaultValue });
  },

  destroyed() {
    this.controls.abort();
  }
};
