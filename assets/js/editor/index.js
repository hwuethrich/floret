import { mountAssist } from "./assist.js";
import { highlight } from "./highlight.js";

export function mountEditor(source, signal, savedDraft) {
  const numbers = document.querySelector("#numbers");
  const highlightLayer = document.querySelector("#highlight");
  const position = document.querySelector("#position");
  let masked;

  function syncScroll() {
    highlightLayer.scrollTop = numbers.scrollTop = source.scrollTop;
    highlightLayer.scrollLeft = source.scrollLeft;
  }

  function showPosition() {
    const caret = source.selectionDirection === "backward" ? source.selectionStart : source.selectionEnd;
    const lines = source.value.slice(0, caret).split("\n");
    position.textContent = `Ln ${lines.length}, Col ${lines.at(-1).length + 1}`;
  }

  function render() {
    const code = source.value;
    const lines = code.split("\n").length;
    numbers.textContent = Array.from({ length: lines }, (_, i) => i + 1).join("\n");

    const result = highlight(code);
    masked = result.masked;
    highlightLayer.replaceChildren(result.fragment, "\u200b");
    syncScroll();
    showPosition();
  }

  source.addEventListener("input", render, { signal });
  source.addEventListener("scroll", syncScroll, { signal });
  source.addEventListener("selectionchange", showPosition, { signal });
  render();
  const closeAssist = mountAssist(source, highlightLayer, () => masked, signal);

  const toggle = document.querySelector("#examples");
  const choices = document.querySelector("#choices");
  const restore = document.querySelector("#restore");
  const buttons = choices.querySelectorAll("[data-example]");
  const examples = new Set(Array.from(buttons, button => button.dataset.source));
  examples.add(source.defaultValue);
  let draft = savedDraft;

  function setOpen(open) {
    choices.hidden = !open;
    toggle.setAttribute("aria-expanded", String(open));
  }

  toggle.addEventListener("click", () => setOpen(choices.hidden), { signal });
  document.addEventListener("click", event => {
    if (!event.target.closest(".examples")) setOpen(false);
  }, { signal });
  document.addEventListener("keydown", event => {
    if (event.key === "Escape" && !choices.hidden) {
      setOpen(false);
      toggle.focus();
    }
  }, { signal });

  function loadExample(code) {
    closeAssist();
    if (code === undefined) {
      source.value = draft;
      draft = undefined;
    } else {
      if (!examples.has(source.value)) draft = source.value;
      examples.add(code);
      source.value = code;
    }
    restore.hidden = draft == null;
    setOpen(false);
    source.focus();
    source.setSelectionRange(0, 0);
    source.scrollTo(0, 0);
    render();
  }

  choices.addEventListener("click", event => {
    const button = event.target.closest("button");
    if (button) loadExample(button.dataset.source);
  }, { signal });

  restore.hidden = draft == null;
  return { loadExample, snapshot: () => ({ source: source.value, draft }) };
}
