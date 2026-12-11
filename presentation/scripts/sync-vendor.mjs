// Copies the third-party files the deck needs from node_modules into assets/,
// so index.html only ever references committed files under assets/.
// Runs on `npm install` (postinstall) and manually via `npm run vendor`.
import { copyFileSync, existsSync, mkdirSync, rmSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const nm = join(root, "node_modules");

const copies = [
  ["reveal.js/dist/reveal.css", "assets/vendor/reveal/reveal.css"],
  ["reveal.js/dist/reveal.js", "assets/vendor/reveal/reveal.js"],
  // speaker notes (aside.notes in index.html)
  ["reveal.js/plugin/notes/notes.js", "assets/vendor/reveal/notes.js"],
];

// start from a clean vendor dir so stale files never linger
rmSync(join(root, "assets/vendor"), { recursive: true, force: true });

for (const [src, dest] of copies) {
  const from = join(nm, src);
  if (!existsSync(from)) {
    console.error(`missing ${from} - run npm install first`);
    process.exit(1);
  }
  const to = join(root, dest);
  mkdirSync(dirname(to), { recursive: true });
  copyFileSync(from, to);
  console.log(`${src} -> ${dest}`);
}
