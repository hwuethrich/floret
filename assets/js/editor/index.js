import { mountAssist } from "./assist.js";
import { highlight } from "./highlight.js";

export function mountEditor(source, signal, savedDraft) {
  const numbers = document.querySelector("#numbers");
  const highlightLayer = document.querySelector("#highlight");
  const position = document.querySelector("#position");
  const picker = source.form.querySelector("#examples");
  const restore = picker.querySelector("#restore");

  const files = new Map();
  for (const option of picker.querySelectorAll("[data-source]")) {
    files.set(option.dataset.source, option.value);
  }
  let loaded = source.defaultValue;
  let draft = savedDraft;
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
    picker.value = files.get(code) ?? "";
    restore.hidden = draft == null;
    restore.disabled = draft == null;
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

  function loadExample(code) {
    closeAssist();
    if (code === undefined) {
      source.value = draft;
      draft = undefined;
    } else {
      // Home demos and docs snippets can be unedited without a catalogue entry.
      if (source.value !== loaded && !files.has(source.value)) draft = source.value;
      source.value = code;
    }
    loaded = code;
    source.setSelectionRange(0, 0);
    source.scrollTo(0, 0);
    render();
  }

  picker.addEventListener("change", () => {
    loadExample(picker.selectedOptions[0].dataset.source);
  }, { signal });

  return { loadExample, snapshot: () => ({ source: source.value, draft }) };
}
