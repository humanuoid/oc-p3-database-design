// Builds the final deliverable: one self-contained HTML file at dist/index.html.
// Inlines reveal.js + the notes plugin + the deck scripts, the stylesheets and
// the images of assets/img/ (base64 data URIs), so the file works alone, with
// no server and no assets/ folder next to it.
// The livereload client is NOT included: it is injected by serve.mjs only.
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { dirname, extname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const read = (p) => readFileSync(join(root, p));
const dataUri = (file) => {
  const mime = {
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".svg": "image/svg+xml",
  }[extname(file).toLowerCase()];
  if (!mime) throw new Error(`unsupported asset type: ${file}`);
  return `data:${mime};base64,${readFileSync(file).toString("base64")}`;
};

// vendor files are npm-generated (scripts/sync-vendor.mjs, run by the
// prebuild hook); fail with a clear message if they are missing
for (const required of ["assets/vendor/reveal/reveal.js", "assets/vendor/reveal/notes.js"]) {
  if (!existsSync(join(root, required))) {
    console.error(`missing ${required} - run npm install first`);
    process.exit(1);
  }
}

let html = read("index.html").toString("utf8");

// <img src="..."> -> base64 data URI. Done BEFORE the scripts are inlined:
// reveal.js holds <img src="..."> template strings of its own, which must
// not be rewritten.
html = html.replace(/<img([^>]*?)\ssrc="([^"]+)"/g, (m, attrs, src) => `<img${attrs} src="${dataUri(join(root, src))}"`);

// <link rel="stylesheet" href="..."> -> <style>, with url(...) as data URIs
html = html.replace(/<link rel="stylesheet" href="([^"]+)">/g, (m, href) => {
  let css = read(href).toString("utf8");
  css = css.replace(/url\("([^"]+)"\)/g, (m2, url) => `url("${dataUri(join(root, dirname(href), url))}")`);
  return `<style>\n${css}\n</style>`;
});

// <script src="..."></script> -> inline <script>
html = html.replace(/<script src="([^"]+)"><\/script>/g, (m, src) => {
  const js = read(src).toString("utf8").replace(/<\/script/gi, "<\\/script");
  return `<script>\n${js}\n</script>`;
});

mkdirSync(join(root, "dist"), { recursive: true });
const out = join(root, "dist", "index.html");
writeFileSync(out, html);
console.log(`dist/index.html written (${(statSync(out).size / 1024).toFixed(0)} Ko)`);
