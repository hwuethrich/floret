import { complete, documentation, enclosingOpen, insertion } from "./completions.js";

// The syntax layer mirrors the textarea's font, tabs and scroll position.
// Measure the actual text so the popup also lines up after non-ASCII text.
function anchorRect(highlight, offset) {
  for (const child of highlight.childNodes) {
    const text = child.firstChild ?? child;
    if (offset < text.length) {
      const range = document.createRange();
      range.setStart(text, offset);
      range.collapse(true);
      return range.getBoundingClientRect();
    }
    offset -= text.length;
  }
}

function writeDocs(panel, entry) {
  panel.replaceChildren();
  for (const { signature, doc } of entry.docs) {
    const title = document.createElement("strong");
    title.className = "mb-1 block font-mono font-semibold text-[#2d346a] not-first:mt-2.5";
    title.textContent = entry.module + "." + signature;
    panel.append(title);
    doc.split("`").forEach((part, i) => {
      if (i % 2 === 0) return panel.append(part);
      const code = document.createElement("code");
      code.className = "text-[.96em] leading-normal text-[#6741ba]";
      code.textContent = part;
      panel.append(code);
    });
  }
  panel.scrollTop = 0;
}

export function mountAssist(source, highlight, getCode, signal) {
  const popup = document.querySelector("#assist");
  const list = document.querySelector("#functions");
  const docs = document.querySelector("#function-doc");
  const pairs = new Map();
  let menu, anchor, caret, hoverTimer;
  let selected = 0;
  let hovering = false;
  let inserting = false;

  function close() {
    clearTimeout(hoverTimer);
    menu = null;
    hovering = false;
    popup.hidden = list.hidden = true;
    source.removeAttribute("aria-activedescendant");
    source.setAttribute("aria-describedby", "error");
  }

  function place() {
    if (popup.hidden) return;
    const rect = anchorRect(highlight, anchor);
    const box = source.getBoundingClientRect();
    if (!rect || rect.bottom < box.top || rect.top > box.bottom) return close();
    const viewport = window.visualViewport;
    const top = (viewport?.offsetTop ?? 0) + 8;
    const bottom = top + (viewport?.height ?? innerHeight) - 16;
    const above = rect.top - top - 8;
    const below = bottom - rect.bottom - 8;
    const flip = below < (menu ? 300 : 160) && above > below;
    const left = Math.max(10, Math.min(rect.left, innerWidth - popup.offsetWidth - 10));
    popup.style.left = left + "px";
    popup.style.maxHeight = Math.max(0, flip ? above : below) + "px";
    popup.style.top = (flip ? rect.top - 8 - popup.offsetHeight : rect.bottom + 8) + "px";
  }

  function select(index) {
    const options = list.children;
    options[selected]?.setAttribute("aria-selected", "false");
    selected = (index + options.length) % options.length;
    const option = options[selected];
    option.setAttribute("aria-selected", "true");
    source.setAttribute("aria-activedescendant", option.id);
    writeDocs(docs, menu.matches[selected]);
    place();
    option.scrollIntoView({ block: "nearest" });
  }

  function showDocs(info, hover = false) {
    close();
    if (!info) return;
    hovering = hover;
    anchor = info.offset;
    caret = source.selectionStart;
    writeDocs(docs, info.entry);
    source.setAttribute("aria-describedby", "error function-doc");
    popup.hidden = false;
    place();
  }

  function update(manual = false) {
    close();
    const code = getCode();
    caret = source.selectionStart;
    if (caret !== source.selectionEnd || code[caret - 1] === "\0") return;
    menu = complete(code, caret, manual);
    if (!menu) return showDocs(documentation(code, caret));

    anchor = menu.start;
    const options = menu.matches.map(({ name, module }, i) => {
      const option = document.createElement("div");
      option.className = [
        "flex cursor-pointer items-center justify-between rounded-[7px] px-2.5 py-1.75 font-mono text-[14px] leading-4.5",
        "aria-selected:bg-blush aria-selected:text-berry-dark",
        "forced-colors:aria-selected:outline-2 forced-colors:aria-selected:-outline-offset-2 forced-colors:aria-selected:outline-[Highlight]"
      ].join(" ");
      option.id = "function-" + i;
      option.setAttribute("role", "option");
      option.dataset.index = i;
      const label = document.createElement("span");
      const prefix = document.createElement("mark");
      prefix.className = "bg-transparent font-bold text-berry";
      prefix.textContent = menu.prefix;
      label.append(prefix, name.slice(menu.prefix.length));
      const owner = document.createElement("small");
      owner.className = "font-system text-[12px] text-muted [line-height:normal]";
      owner.textContent = module;
      option.append(label, owner);
      return option;
    });
    list.replaceChildren(...options);
    list.hidden = popup.hidden = false;
    select(0);
  }

  function accept(index) {
    const { start, end, matches } = menu;
    const { text, cursor, paired } = insertion(getCode(), menu, matches[index]);
    close();
    // Native insertion preserves the textarea's undo history where supported.
    inserting = true;
    source.setSelectionRange(start, end);
    if (!document.execCommand?.("insertText", false, text)) {
      source.setRangeText(text, start, end, "end");
      source.dispatchEvent(new Event("input", { bubbles: true }));
    }
    inserting = false;
    source.setSelectionRange(cursor, cursor);
    if (paired) pairs.set(cursor - 1, source.value.length - cursor);
    showDocs(documentation(getCode(), cursor));
  }

  // Track an inserted pair by its distances from the two ends of the
  // sketch. Editing the arguments leaves both distances unchanged.
  source.addEventListener("beforeinput", event => {
    const pos = source.selectionStart;
    const code = getCode();
    if (event.data !== ")" || code[pos] !== ")" || pos !== source.selectionEnd ||
        event.isComposing || !event.cancelable) return;
    const open = enclosingOpen(code, pos);
    if (pairs.get(open) !== code.length - pos) return;
    event.preventDefault();
    pairs.delete(open);
    source.setSelectionRange(pos + 1, pos + 1);
    showDocs(documentation(code, pos + 1));
  }, { signal });

  source.addEventListener("input", event => {
    if (inserting) return;
    if (event.isComposing || event.inputType === "insertFromPaste" ||
        event.inputType === "insertLineBreak" || event.inputType?.startsWith("history")) return close();
    update();
  }, { signal });

  source.addEventListener("keydown", event => {
    if (event.isComposing) return;
    if (event.ctrlKey && event.code === "Space") {
      event.preventDefault();
      if (event.shiftKey) showDocs(documentation(getCode(), source.selectionStart, true));
      else update(true);
      return;
    }
    if (event.key === "Escape" && !popup.hidden) {
      event.preventDefault();
      return close();
    }
    if (event.ctrlKey || event.metaKey || event.altKey || event.shiftKey) {
      if (event.key === "Enter") close();
      return;
    }
    if (!menu) return;
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault();
      select(selected + (event.key === "ArrowDown" ? 1 : -1));
    } else if (event.key === "Enter" || event.key === "Tab") {
      event.preventDefault();
      accept(selected);
    }
  }, { signal });

  source.addEventListener("selectionchange", () => {
    for (const [open, tail] of pairs) {
      if (source.selectionStart <= open || source.selectionEnd > getCode().length - tail) pairs.delete(open);
    }
    if (source.selectionStart !== caret || source.selectionEnd !== caret) close();
  }, { signal });
  source.addEventListener("blur", close, { signal });
  source.addEventListener("scroll", place, { signal });
  window.addEventListener("resize", place, { signal });
  window.addEventListener("scroll", place, { signal });
  window.visualViewport?.addEventListener("resize", place, { signal });
  signal.addEventListener("abort", close, { once: true });

  popup.addEventListener("mousedown", event => event.preventDefault(), { signal });
  list.addEventListener("pointermove", event => {
    const option = event.target.closest("[role=option]");
    if (option && Number(option.dataset.index) !== selected) select(Number(option.dataset.index));
  }, { signal });
  list.addEventListener("click", event => {
    const option = event.target.closest("[role=option]");
    if (option && menu) accept(Number(option.dataset.index));
  }, { signal });

  // Avoid hit-testing the whole highlight layer while the pointer is moving.
  source.addEventListener("pointermove", event => {
    clearTimeout(hoverTimer);
    if (event.pointerType !== "mouse" || menu || (!popup.hidden && !hovering)) return;
    hoverTimer = setTimeout(() => {
      for (const span of highlight.querySelectorAll(".function")) {
        const box = span.getBoundingClientRect();
        if (event.clientX >= box.left && event.clientX <= box.right &&
            event.clientY >= box.top && event.clientY <= box.bottom) {
          return showDocs(documentation(getCode(), Number(span.dataset.offset), true), true);
        }
      }
      close();
    }, 300);
  }, { signal });

  source.addEventListener("pointerleave", event => {
    clearTimeout(hoverTimer);
    if (hovering && !popup.contains(event.relatedTarget)) close();
  }, { signal });
  popup.addEventListener("pointerleave", () => { if (hovering) close(); }, { signal });
  return () => {
    pairs.clear();
    close();
  };
}
