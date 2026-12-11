// Static server for the deck with live reload: `npm start` (or `make start`),
// then http://localhost:8080
//
// - serves presentation/ as-is; index.html gets a livereload <script> injected
//   on the fly (it is never part of the built dist/index.html)
// - watches the deck files and pushes "reload" over Server-Sent Events
//   (/livereload) whenever one of them changes
import { watch, existsSync } from "node:fs";
import { readFile } from "node:fs/promises";
import { createServer } from "node:http";
import { dirname, extname, join, normalize } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const port = Number(process.env.PORT || 8080);

const types = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".woff2": "font/woff2",
};

const clients = new Set();

createServer(async (req, res) => {
  const path = decodeURIComponent(new URL(req.url, "http://localhost").pathname);

  if (path === "/livereload") {
    res.writeHead(200, {
      "content-type": "text/event-stream",
      "cache-control": "no-cache",
      connection: "keep-alive",
    });
    res.write("retry: 1000\n\n");
    clients.add(res);
    req.on("close", () => clients.delete(res));
    return;
  }

  try {
    let p = path;
    if (p.endsWith("/")) p += "index.html";
    const file = normalize(join(root, p));
    if (!file.startsWith(root)) {
      res.writeHead(403);
      res.end();
      return;
    }
    const body = await readFile(file);
    const type = types[extname(file)] || "application/octet-stream";
    if (type.startsWith("text/html")) {
      // inject the live-reload client only when served, never in the build
      const html = body
        .toString("utf8")
        .replace("</body>", '  <script src="/assets/js/livereload.js"></script>\n</body>');
      res.writeHead(200, { "content-type": type });
      res.end(html);
      return;
    }
    res.writeHead(200, { "content-type": type });
    res.end(body);
  } catch {
    res.writeHead(404);
    res.end("not found");
  }
}).listen(port, () => {
  console.log(`deck: http://localhost:${port}  (live reload actif)`);
});

// live reload: watch the deck files. Non-recursive on purpose, so changes
// inside node_modules/ or dist/ never trigger a reload.
const watchDirs = [
  ".",
  "assets",
  "assets/css",
  "assets/img",
  "assets/js",
  "assets/vendor",
  "assets/vendor/reveal",
  "scripts",
];
let timer = null;
for (const dir of watchDirs) {
  const full = join(root, dir);
  if (!existsSync(full)) continue;
  watch(full, (event, filename) => {
    if (!filename || filename.startsWith(".")) return;
    clearTimeout(timer);
    timer = setTimeout(() => {
      for (const client of clients) client.write("data: reload\n\n");
      console.log(`reload <- ${filename}`);
    }, 100);
  });
}
