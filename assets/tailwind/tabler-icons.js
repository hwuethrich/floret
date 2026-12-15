import fs from "node:fs";
import path from "node:path";
import plugin from "tailwindcss/plugin";

// Index filenames once. Tailwind reads and embeds only the icons used by the UI.
export default plugin(({ matchComponents }) => {
  const values = {};
  for (const style of ["outline", "filled"]) {
    const directory = path.join(__dirname, "../../deps/tabler_icons/icons", style);
    const suffix = style === "filled" ? "-filled" : "";
    for (const file of fs.readdirSync(directory)) {
      if (!file.endsWith(".svg")) continue;
      values[path.basename(file, ".svg") + suffix] = { file: path.join(directory, file) };
    }
  }

  matchComponents({
    tabler({ file }) {
      if (!file) return {};
      const svg = fs.readFileSync(file, "utf8")
        .replace(/^[\s\S]*?<svg/, "<svg")
        .replace(/\s+/g, " ");
      const mask = "var(--tabler-icon) center / contain no-repeat";
      return {
        "--tabler-icon": `url("data:image/svg+xml,${encodeURIComponent(svg)}")`,
        "-webkit-mask": mask,
        mask,
        backgroundColor: "currentColor",
        display: "inline-block",
        verticalAlign: "middle",
        width: "1.125rem",
        height: "1.125rem",
      };
    },
  }, { values });
});
