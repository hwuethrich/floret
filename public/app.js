import "./editor.js";
import { mountPlayer } from "./player.js";

const source = document.querySelector("#source");
const runButton = document.querySelector("#run");
const resetButton = document.querySelector("#reset");
const status = document.querySelector("#status");
const errorBox = document.querySelector("#error");
const stage = document.querySelector("#stage");
const preview = document.querySelector(".preview");
const expand = document.querySelector("#expand");
const guide = document.querySelector("dialog");

let vm;
let player;

function setStatus(state, label, message = "") {
  status.dataset.state = state;
  status.textContent = label;
  errorBox.hidden = !message;
  errorBox.textContent = message;
  runButton.disabled = !vm || state === "busy";
  resetButton.disabled = state === "busy" && !vm;
}

function present(reel) {
  player.present(reel);
  stage.classList.add("loaded");
  const swatches = reel.colors.slice(0, 12).map(([r, g, b]) => {
    const swatch = document.createElement("i");
    swatch.style.backgroundColor = `rgb(${r},${g},${b})`;
    swatch.title = "#" + [r, g, b].map(x => x.toString(16).padStart(2, "0")).join("");
    return swatch;
  });
  document.querySelector("#swatches").replaceChildren(...swatches);
  const spinning = reel.scene[0] === "word";
  const group = spinning ? reel.scene[2] : reel.scene;
  const motion = spinning ? `${reel.scene[1].every}s loop` : "Still";
  const details = `${group[1].length} petals · ${motion}`;
  document.querySelector("#details").textContent = details;
  stage.setAttribute("aria-label", details);
}

async function run(code) {
  const active = vm;
  setStatus("busy", "Running…");
  try {
    const reply = await active.tryCall("evaluator", ["eval", code], { timeoutMs: 5000 });
    if (active !== vm) return;
    if (!reply.ok) {
      if (reply.error?.t === "timeout") {
        throw new Error("Timed out after 5 seconds. The sketch may still be running. Reset runtime to stop it.");
      }
      throw new Error(reply.error?.message ?? "VM call failed");
    }
    if (!reply.data.ok) throw new Error(reply.data.message);
    present(reply.data.reel);
    setStatus("ready", "Ready");
  } catch (error) {
    if (active === vm) setStatus("error", "Error", error.message);
  }
}

function stop() {
  const previous = vm;
  vm = undefined;
  previous?.deinit();
}

async function start(initial) {
  stop();
  setStatus("busy", initial ? "Starting runtime…" : "Resetting…");
  try {
    player ??= mountPlayer(stage);
    if (!window.crossOriginIsolated || typeof SharedArrayBuffer === "undefined") {
      throw new Error("Use localhost or HTTPS with COOP: same-origin and COEP: require-corp. SharedArrayBuffer must be available.");
    }
    const { Popcorn } = await import("./out/index.mjs");
    let instance;
    instance = await Popcorn.init({
      onError(event) {
        console.error(event);
        // Popcorn shuts down the worker after invoking this callback.
        if (instance && vm === instance) {
          vm = undefined;
          setStatus("error", "Runtime stopped", "Reset runtime to start a fresh Elixir VM.");
        }
      }
    });
    vm = instance;
    setStatus("ready", "Ready");
    // Never run edits, restored text or linked content during startup.
    if (initial && source.value === source.defaultValue) await run(source.defaultValue);
  } catch (error) {
    setStatus("error", "Startup failed", `${error.message}\nCheck the public/out build, worker URLs and Wasm MIME type, then reset runtime.`);
  }
}

runButton.addEventListener("click", () => run(source.value));
resetButton.addEventListener("click", () => start(false));
if (!/Mac|iPhone|iPad/.test(navigator.platform)) {
  runButton.querySelector("kbd").textContent = "Ctrl ↵";
}

document.querySelector("#guide").addEventListener("click", () => guide.showModal());
function togglePreview() {
  const expanded = preview.classList.toggle("expanded");
  expand.title = expanded ? "Exit expanded preview" : "Expand preview";
  expand.setAttribute("aria-label", expand.title);
  expand.querySelector("path").setAttribute("d", expanded
    ? "M9 4v5H4m16 0h-5V4M4 15h5v5m6 0v-5h5"
    : "M4 9V4h5m6 0h5v5m0 6v5h-5M9 20H4v-5");
  document.querySelector(".editor").inert = expanded;
  document.querySelector(".masthead").inert = expanded;
}
expand.addEventListener("click", togglePreview);
document.addEventListener("keydown", event => {
  if (event.key === "Escape" && preview.classList.contains("expanded")) togglePreview();
  if (event.key === "Enter" && (event.metaKey || event.ctrlKey) && !guide.open) {
    event.preventDefault();
    if (!event.repeat) runButton.click();
  }
});
window.addEventListener("pagehide", event => {
  if (!event.persisted) {
    stop();
    player?.destroy();
  }
});

start(true);
