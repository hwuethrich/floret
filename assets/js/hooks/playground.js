import { docExamples } from "floret/functions";
import { mountEditor } from "../editor/index.js";
import { mountPlayer } from "../player/index.js";

// A reset can start from a playground reached via a patch from the homepage.
const recoveryKey = "floret:reset:" + new URL("../", import.meta.url).pathname;
let firstMount = true;

function recover() {
  try {
    const saved = JSON.parse(sessionStorage.getItem(recoveryKey));
    sessionStorage.removeItem(recoveryKey);
    return typeof saved?.source === "string" ? saved : null;
  } catch {
    // Browsers with storage disabled can still run sketches.
    return null;
  }
}

function bindControls(run, signal, js) {
  const preview = document.querySelector("#preview");
  const expand = document.querySelector("#expand");

  if (!/Mac|iPhone|iPad/.test(navigator.platform)) {
    run.querySelector("kbd").textContent = "Ctrl ↵";
  }

  function togglePreview() {
    const expanded = !preview.classList.contains("expanded");
    js.toggleClass(preview, "expanded");
    expand.title = expanded ? "Exit expanded preview" : "Expand preview";
    expand.setAttribute("aria-label", expand.title);
    for (const el of document.querySelectorAll("#editor, #masthead")) {
      if (expanded) js.setAttribute(el, "inert", "");
      else js.removeAttribute(el, "inert");
    }
  }

  expand.addEventListener("click", togglePreview, { signal });
  document.addEventListener("keydown", event => {
    if (run.closest("[hidden]")) return;
    if (event.key === "Escape" && preview.classList.contains("expanded")) togglePreview();
    if (event.key === "Enter" && (event.metaKey || event.ctrlKey)) {
      event.preventDefault();
      if (!event.repeat && !run.disabled) run.click();
    }
  }, { signal });
}

export const Playground = {
  mounted() {
    const source = this.el.querySelector("#source");
    const run = this.el.querySelector("#run");
    const saved = recover();
    if (saved) source.value = saved.source;

    this.controls = new AbortController();
    const { loadExample, snapshot } = mountEditor(source, this.controls.signal, saved?.draft);
    bindControls(run, this.controls.signal, this.js());
    this.player = mountPlayer(this.el.querySelector("#preview"));
    this.handleEvent("floret:example", ({ source }) => {
      loadExample(source);
      run.click();
    });
    this.handleEvent("floret:render", result => {
      try {
        this.player.present(result);
      } catch (error) {
        this.pushEvent("render_error", { message: error.message });
      }
    });

    // Keep the escape hatch outside the VM, even when it is unresponsive.
    this.el.querySelector("#reset").addEventListener("click", () => {
      try {
        sessionStorage.setItem(recoveryKey, JSON.stringify(snapshot()));
      } catch {
        const error = this.el.querySelector("#error");
        error.textContent = "Cannot save your draft for reset. Copy your code before reloading.";
        error.hidden = false;
        return;
      }
      // Popcorn's dev server needs the explicit file for nested pages.
      location.replace("playground/index.html" + location.search + location.hash);
    }, { signal: this.controls.signal });

    // Only built-in sketches may run automatically. Never execute a recovered draft.
    if (firstMount && !saved && source.value === source.defaultValue) {
      const id = new URLSearchParams(location.search).get("doc");
      if (id && Object.hasOwn(docExamples, id)) loadExample(docExamples[id]);
      run.click();
    }
    firstMount = false;
  },

  destroyed() {
    this.controls.abort();
    this.player.destroy();
  }
};
