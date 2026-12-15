const tokens = /(?<comment>#[^\n]*)|(?<string>"(?:\\[\s\S]|[^"\\])*"?|'(?:\\[\s\S]|[^'\\])*'?)|(?<atom>:[a-z_]\w*[?!]?)|(?<keyword>\b(?:import|def|defmodule|defstruct|defimpl|do|end|fn|if|else|for|case|when)\b|\b\w+:)|(?<module>\b[A-Z]\w*)|(?<pipe>\|>)|(?<function>\b[a-z_]\w*[?!]?(?=\())|(?<number>\b\d+(?:\.\d+)?\b)/g;

const colors = {
  keyword: "text-keyword",
  pipe: "text-keyword",
  module: "text-atom",
  atom: "text-atom",
  function: "text-function",
  number: "text-number",
  string: "text-string",
  comment: "text-comment"
};

export function highlight(code) {
  const fragment = document.createDocumentFragment();
  const chunks = [];
  let start = 0;
  for (const match of code.matchAll(tokens)) {
    const plain = code.slice(start, match.index);
    fragment.append(plain);
    const span = document.createElement("span");
    const kind = Object.keys(match.groups).find(key => match.groups[key] !== undefined);
    span.className = kind + " " + colors[kind];
    span.textContent = match[0];
    if (match.groups.function) span.dataset.offset = match.index;
    // Keep textarea offsets intact while hiding quotes, comments and their parentheses.
    const literal = match.groups.comment || match.groups.string;
    chunks.push(plain, literal ? "\0".repeat(literal.length) : match[0]);
    fragment.append(span);
    start = match.index + match[0].length;
  }
  fragment.append(code.slice(start));
  return { fragment, masked: chunks.join("") + code.slice(start) };
}
