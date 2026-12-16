import { mountAssist } from "./assist.js";
import { highlight } from "./highlight.js";

export function mountEditor(source, signal, savedDraft, onEdit) {
  const numbers = source.form.querySelector("#numbers");
  const highlightLayer = source.form.querySelector("#highlight");
  const position = source.form.querySelector("#position");
  const picker = source.form.querySelector("#examples");
  const restore = picker.querySelector("#restore");

  let loaded = source.defaultValue;
  let filename = picker.value;
  let edited = false;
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
    picker.value = code === loaded ? filename : "";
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

  picker.addEventListener("change", () => { edited = false; }, { signal });
  source.addEventListener("input", () => {
    render();
    if (!edited) {
      edited = true;
      onEdit();
    }
  }, { signal });
  source.addEventListener("scroll", syncScroll, { signal });
  source.addEventListener("selectionchange", showPosition, { signal });
  render();
  const closeAssist = mountAssist(source, highlightLayer, () => masked, signal);

  function loadExample({ source: code, example, origin } = {}) {
    // Typing or another selection can supersede a pending picker response.
    if (origin !== "link" && picker.value !== (example ?? "restore")) return;
    closeAssist();
    if (code === undefined) {
      source.value = draft;
      draft = undefined;
    } else {
      if (source.value !== loaded) draft = source.value;
      source.value = code;
    }
    loaded = code;
    filename = example ?? "";
    edited = false;
    source.setSelectionRange(0, 0);
    source.scrollTo(0, 0);
    render();
  }

  return { loadExample, snapshot: () => ({ source: source.value, draft }) };
}
