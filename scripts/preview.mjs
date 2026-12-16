import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { extname, resolve, sep } from "node:path";
import { fileURLToPath } from "node:url";
import { once } from "node:events";

const publicDir = fileURLToPath(new URL("../public/", import.meta.url));
const types = {
  ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".mjs": "text/javascript",
  ".svg": "image/svg+xml", ".wasm": "application/wasm", ".json": "application/json", ".css": "text/css",
  ".mp3": "audio/mpeg", ".ico": "image/x-icon"
};

export async function preview(port = 0, { prefix = "/", isolation = true, dir = publicDir } = {}) {
  const root = resolve(dir) + sep;
  const headers = isolation ? {
    "Cross-Origin-Opener-Policy": "same-origin",
    "Cross-Origin-Embedder-Policy": "require-corp"
  } : {};
  const server = createServer(async (req, res) => {
    const { pathname, search } = new URL(req.url, "http://localhost");
    if (!pathname.startsWith(prefix)) return res.writeHead(404).end();
    const path = "/" + pathname.slice(prefix.length);
    if (path === "/doc" || path === "/playground") {
      return res.writeHead(301, { Location: prefix + path.slice(1) + "/" + search }).end();
    }
    const file = resolve(root, "." + path + (path.endsWith("/") ? "index.html" : ""));
    if (!file.startsWith(root) || req.method !== "GET") return res.writeHead(403).end();
    try {
      const data = await readFile(file);
      res.writeHead(200, {
        "Content-Type": types[extname(file)] ?? "application/octet-stream",
        ...headers,
        "Cache-Control": "no-cache"
      }).end(data);
    } catch {
      res.writeHead(404).end();
    }
  });
  server.listen(port, "127.0.0.1");
  await once(server, "listening");
  return { server, url: `http://127.0.0.1:${server.address().port}${prefix}` };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { url } = await preview(Number(process.argv[2] ?? 4000));
  console.log(url);
}
