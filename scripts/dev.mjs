import { spawnSync } from "node:child_process";
import { statSync, watch } from "node:fs";
import { parseArgs } from "node:util";
import { preview } from "./preview.mjs";

const { values } = parseArgs({
  options: {
    port: { type: "string", default: "4000" },
    dir: { type: "string", default: "public" },
    "out-dir": { type: "string" }
  }
});

const args = ["popcorn.cook"];
if (values["out-dir"]) args.push("--out-dir", values["out-dir"]);

// Each cook gets a fresh VM. Serialize builds so they never replace the same
// runtime files concurrently, and keep serving after a compilation error.
function cook() {
  return spawnSync("mix", args, { stdio: ["ignore", "inherit", "inherit"] }).status === 0;
}

// The parent Mix task closes the pipe when it stops.
process.stdin.resume().on("end", () => process.exit());
if (!cook()) process.exit(1);
const { dir, port } = values;
const { url } = await preview(Number(port), { dir }).catch(error => {
  if (error.code !== "EADDRINUSE") throw error;
  console.warn(`Port ${port} is in use. Choosing a free port.`);
  return preview(0, { dir });
});
console.log("Floret dev server:", url);

let timer;
for (const path of ["lib", "config", "priv", "assets", "docs/learn", "mix.exs", "public/index.html"]) {
  watch(path, { recursive: statSync(path).isDirectory() }, () => {
    clearTimeout(timer);
    timer = setTimeout(() => {
      console.log(cook() ? "Floret rebuilt. Refresh the browser." : "Build failed. Waiting for changes.");
    }, 200);
  });
}
