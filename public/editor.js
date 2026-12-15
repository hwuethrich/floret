import { mountAssist } from "./assist.js";

// The textarea is the sole source of text for the VM.
const tokens = /(?<comment>#[^\n]*)|(?<string>"(?:\\[\s\S]|[^"\\])*"?|'(?:\\[\s\S]|[^'\\])*'?)|(?<keyword>\b(?:import|def|defmodule|defstruct|defimpl|do|end|fn|if|else|for|case|when)\b|\b\w+:)|(?<module>\b[A-Z]\w*)|(?<pipe>\|>)|(?<function>\b[a-z_]\w*[?!]?(?=\())|(?<number>\b\d+(?:\.\d+)?\b)/g;

export function mountEditor(source, signal, savedDraft) {
  const numbers = document.querySelector("#numbers");
  const highlight = document.querySelector("#highlight");
  const position = document.querySelector("#position");
  let masked;

  function syncScroll() {
    highlight.scrollTop = numbers.scrollTop = source.scrollTop;
    highlight.scrollLeft = source.scrollLeft;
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

    const fragment = document.createDocumentFragment();
    const chunks = [];
    let start = 0;
    for (const match of code.matchAll(tokens)) {
      const plain = code.slice(start, match.index);
      fragment.append(plain);
      const span = document.createElement("span");
      span.className = Object.keys(match.groups).find(key => match.groups[key] !== undefined);
      span.textContent = match[0];
      if (match.groups.function) span.dataset.offset = match.index;
      // Keep textarea offsets intact while hiding quotes, comments and their parentheses.
      const literal = match.groups.comment || match.groups.string;
      chunks.push(plain, literal ? "\0".repeat(literal.length) : match[0]);
      fragment.append(span);
      start = match.index + match[0].length;
    }
    masked = chunks.join("") + code.slice(start);
    fragment.append(code.slice(start) + "\u200b");
    highlight.replaceChildren(fragment);
    syncScroll();
    showPosition();
  }

  source.addEventListener("input", render, { signal });
  source.addEventListener("scroll", syncScroll, { signal });
  source.addEventListener("selectionchange", showPosition, { signal });
  render();
  const closeAssist = mountAssist(source, highlight, () => masked, signal);

  const toggle = document.querySelector("#examples");
  const choices = document.querySelector("#choices");
  const restore = document.querySelector("#restore");
  const buttons = choices.querySelectorAll("[data-example]");
  const examples = new Set(Array.from(buttons, button => button.dataset.source));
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

  choices.addEventListener("click", event => {
    const button = event.target.closest("button");
    if (!button) return;
    closeAssist();
    if (button === restore) {
      source.value = draft;
      draft = undefined;
    } else {
      if (!examples.has(source.value)) draft = source.value;
      source.value = button.dataset.source;
    }
    restore.hidden = draft == null;
    setOpen(false);
    source.focus();
    source.setSelectionRange(0, 0);
    source.scrollTo(0, 0);
    render();
  }, { signal });

  restore.hidden = draft == null;
  return () => ({ source: source.value, draft });
}
