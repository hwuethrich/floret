// Search the build's BEAM documentation locally. Never evaluate a partial sketch.
import index from "./out/functions.js";

const modules = new Map(Object.entries(index).map(([module, functions]) => [
  module,
  Object.entries(functions).map(([name, docs]) => ({
    name, module, docs,
    pipe: docs.some(({ signature }) => /^\w+\((?:pic|items|front|back|top|left|value)[,)]/.test(signature))
  })).sort((a, b) => a.name.localeCompare(b.name, "en"))
]));

function functions(module) {
  if (module) return modules.get(module) ?? [];
  return [...modules.get("Pipette"), ...modules.get("Kernel")];
}

// An unqualified identifier, a remote call (including :math) or a blank
// position. Never treat an atom, a map field or a keyword key as a function.
function identifier(code, pos) {
  const before = code.slice(0, pos);
  const match = before.match(/(?:^|[^\w.:!?])((?:([A-Z]\w*|:math)\.)?([a-z_]\w*[!?]?)?)$/);
  if (!match) return;
  const [, token, module, prefix = ""] = match;
  const start = pos - prefix.length;
  const end = prefix ? pos + code.slice(pos).match(/^\w*[!?]?/)[0].length : pos;
  if (code[end] === ":" || before.endsWith("\0")) return;
  return { module, prefix, start, end, offset: pos - token.length };
}

export function complete(code, pos, manual = false) {
  const token = identifier(code, pos);
  if (!token) return;
  const { module, prefix, offset } = token;
  const piped = /\|>\s*$/.test(code.slice(0, offset));
  if (!manual && !module && !piped && prefix.length < 2) return;

  const matches = functions(module).filter(item => item.name.startsWith(prefix));
  if (!matches.length) return;
  if (piped) matches.sort((a, b) => Number(b.pipe) - Number(a.pipe));
  return { ...token, piped, matches };
}

export function insertion(code, token, entry) {
  const { start, end, module, piped } = token;
  const qualify = !module && entry.module === "Pipette" && !/\bimport\s+Pipette\b/.test(code);
  const name = (qualify ? "Pipette." : "") + entry.name;
  const existing = code[end] === "(";
  const capture = code[end] === "/";
  const args = entry.docs.some(({ signature }) =>
    piped ? signature.includes(",") : !signature.endsWith("()")
  );
  const text = existing || capture ? name : name + "()";
  const paired = !existing && !capture && args;
  const cursor = start + text.length + (existing ? 1 : paired ? -1 : 0);
  return { text, cursor, paired };
}

function lookup(code, end) {
  const token = identifier(code, end);
  if (!token) return;
  const entry = functions(token.module).find(item => item.name === token.prefix);
  if (entry) return { entry, offset: token.start };
}

// Unmatched delimiters in the masked sketch identify the innermost call,
// including when the arguments span lines or contain nested calls.
export function enclosingOpen(code, pos) {
  let depth = 0;
  for (let i = pos - 1; i >= 0; i--) {
    if (code[i] === ")") depth++;
    if (code[i] !== "(") continue;
    if (depth) depth--;
    else return i;
  }
}

export function documentation(code, pos, onName = false) {
  if (onName) {
    const end = pos + code.slice(pos).match(/^\w*[!?]?/)[0].length;
    const direct = lookup(code, end);
    if (direct) return direct;
  }
  const open = enclosingOpen(code, pos);
  if (open !== undefined) return lookup(code, open);
}
