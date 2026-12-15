const source = document.querySelector("#source");
const numbers = document.querySelector("#numbers");
const highlight = document.querySelector("#highlight");
const position = document.querySelector("#position");

// A visual aid only. The textarea is the sole source of text for the VM.
const tokens = /(?<comment>#[^\n]*)|(?<string>"(?:\\.|[^"\\\n])*"?|'(?:\\.|[^'\\\n])*'?)|(?<keyword>\b(?:import|def|do|end|fn|if|else|for)\b|\b\w+:)|(?<module>\b[A-Z]\w*)|(?<pipe>\|>)|(?<function>\b[a-z_]\w*[?!]?(?=\())|(?<number>\b\d+(?:\.\d+)?\b)/g;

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
  let start = 0;
  for (const match of code.matchAll(tokens)) {
    fragment.append(code.slice(start, match.index));
    const span = document.createElement("span");
    span.className = Object.keys(match.groups).find(key => match.groups[key] !== undefined);
    span.textContent = match[0];
    fragment.append(span);
    start = match.index + match[0].length;
  }
  fragment.append(code.slice(start) + "\u200b");
  highlight.replaceChildren(fragment);
  syncScroll();
  showPosition();
}

source.addEventListener("input", render);
source.addEventListener("scroll", syncScroll);
source.addEventListener("selectionchange", showPosition);
render();

const examples = {
  flower: source.defaultValue,
  sun: `import Sketch

count = Enum.sum([5, 7])

ellipse(7, 32)
|> move(0, -53)
|> repeat(count)
|> in_fan()
|> colored(["#ffc64b", "#ff754a"])
|> spin(every: 2)`,
  orbit: `import Sketch

count = 24

ellipse(6, 6)
|> move(0, -72)
|> repeat(count)
|> in_fan()
|> colored(["#cbb0ff", "#7363e6", "#88ffe4"])
|> spin(every: 12)`,
  still: `import Sketch

count = 16

ellipse(16, 41)
|> move(0, -42)
|> repeat(count)
|> in_fan()
|> colored(["#ff99c8", "#fff3aa"])`
};

const toggle = document.querySelector("#examples");
const choices = document.querySelector("#choices");
const restore = document.querySelector("#restore");
let draft;

function setOpen(open) {
  choices.hidden = !open;
  toggle.setAttribute("aria-expanded", String(open));
}

toggle.addEventListener("click", () => setOpen(choices.hidden));
document.addEventListener("click", event => {
  if (!event.target.closest(".examples")) setOpen(false);
});
document.addEventListener("keydown", event => {
  if (event.key === "Escape" && !choices.hidden) {
    setOpen(false);
    toggle.focus();
  }
});

choices.addEventListener("click", event => {
  const button = event.target.closest("button");
  if (!button) return;
  if (button === restore) {
    source.value = draft;
    draft = undefined;
  } else {
    if (!Object.values(examples).includes(source.value)) draft = source.value;
    source.value = examples[button.dataset.example];
  }
  restore.hidden = draft === undefined;
  setOpen(false);
  source.focus();
  source.setSelectionRange(0, 0);
  source.scrollTo(0, 0);
  render();
});
