// Renders the deck to the formats of the deliverable (16:9 canvas 1280x720):
//   node scripts/pdf.mjs        -> dist/presentation.pdf (pages of 1280x720 px)
//   node scripts/pdf.mjs shots  -> dist/shots/slide-N.png (exactly 1280x720)
//
// Chrome's --print-to-pdf CLI ignores reveal's @page size and prints Letter
// instead, so the DevTools Protocol is used: Page.printToPDF with
// preferCSSPageSize reads the page size the ?print-pdf view writes.
import { spawn } from "node:child_process";
import { existsSync, mkdtempSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const CHROME = process.env.CHROME ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const mode = process.argv[2] === "shots" ? "shots" : "pdf";

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// minimal CDP client: send with awaited responses, events buffered
function connect(wsUrl) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(wsUrl);
    const pending = new Map();
    const events = [];
    const eventWaiters = [];
    let seq = 0;
    ws.addEventListener("message", (e) => {
      const msg = JSON.parse(e.data);
      if (msg.id !== undefined && pending.has(msg.id)) {
        const { resolve, reject } = pending.get(msg.id);
        pending.delete(msg.id);
        msg.error ? reject(new Error(msg.error.message)) : resolve(msg.result);
      } else if (msg.method) {
        events.push(msg);
        const at = eventWaiters.findIndex((w) => w.method === msg.method);
        if (at >= 0) {
          const [waiter] = eventWaiters.splice(at, 1);
          events.pop();
          waiter.resolve(msg);
        }
      }
    });
    ws.addEventListener("open", () =>
      resolve({
        send: (method, params = {}) =>
          new Promise((res, rej) => {
            const id = ++seq;
            pending.set(id, { resolve: res, reject: rej });
            ws.send(JSON.stringify({ id, method, params }));
          }),
        // returns the first buffered or future event of this method
        waitEvent: (method, timeoutMs = 20000) =>
          new Promise((res, rej) => {
            const at = events.findIndex((m) => m.method === method);
            if (at >= 0) {
              const [msg] = events.splice(at, 1);
              res(msg);
              return;
            }
            const timer = setTimeout(() => rej(new Error(`timeout waiting for ${method}`)), timeoutMs);
            eventWaiters.push({ method, resolve: (msg) => { clearTimeout(timer); res(msg); } });
          }),
        close: () => ws.close(),
      })
    );
    ws.addEventListener("error", () => reject(new Error("DevTools websocket failed")));
  });
}

async function main() {
  if (!existsSync(CHROME)) {
    console.error(`Chrome not found at ${CHROME} (set CHROME=...)`);
    process.exit(1);
  }
  const userData = mkdtempSync(join(tmpdir(), "deck-render-"));
  // port 0: Chrome picks a free port and writes it in DevToolsActivePort
  const chrome = spawn(
    CHROME,
    [
      "--headless=new",
      "--disable-gpu",
      "--no-first-run",
      "--no-default-browser-check",
      "--remote-debugging-port=0",
      `--user-data-dir=${userData}`,
      "about:blank",
    ],
    { stdio: "ignore" }
  );

  try {
    const portFile = join(userData, "DevToolsActivePort");
    let port = null;
    for (let i = 0; i < 100 && !port; i++) {
      if (existsSync(portFile)) port = readFileSync(portFile, "utf8").split("\n")[0].trim() || null;
      if (!port) await sleep(150);
    }
    if (!port) throw new Error("Chrome DevTools endpoint never came up");
    const version = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json();
    console.log(`chrome ${version.Browser} on :${port}`);

    // one tab per run, then a page-level websocket
    let target;
    for (const method of ["PUT", "GET"]) {
      const res = await fetch(`http://127.0.0.1:${port}/json/new?${encodeURIComponent("about:blank")}`, { method });
      if (res.ok) {
        target = await res.json();
        break;
      }
    }
    if (!target) throw new Error("cannot create a DevTools target");
    const cdp = await connect(target.webSocketDebuggerUrl);
    await cdp.send("Page.enable");
    await cdp.send("Runtime.enable");
    // the viewport MUST be the slide's own size: any other ratio shifts the
    // composition
    await cdp.send("Emulation.setDeviceMetricsOverride", {
      width: 1280,
      height: 720,
      deviceScaleFactor: 1,
      mobile: false,
    });

    const navigate = async (url) => {
      const loaded = cdp.waitEvent("Page.loadEventFired");
      await cdp.send("Page.navigate", { url });
      await loaded;
    };
    // fonts loaded + the fade transition (150 ms) finished
    const settle = async (extra = 450) => {
      await cdp.send("Runtime.evaluate", {
        expression: `(async () => { await document.fonts.ready; await new Promise(r => setTimeout(r, ${extra})); })()`,
        awaitPromise: true,
      });
    };
    const gotoSlide = async (index) => {
      await cdp.send("Runtime.evaluate", { expression: `Reveal.slide(${index})` });
      await settle();
    };

    if (mode === "shots") {
      const outDir = join(root, "dist", "shots");
      mkdirSync(outDir, { recursive: true });
      await navigate("file://" + join(root, "index.html") + "#/0");
      await settle();
      const total = (await cdp.send("Runtime.evaluate", { expression: "Reveal.getTotalSlides()", returnByValue: true })).result.value;
      for (let i = 0; i < total; i++) {
        await gotoSlide(i);
        const shot = await cdp.send("Page.captureScreenshot", { format: "png" });
        const file = join(outDir, `slide-${i + 1}.png`);
        writeFileSync(file, Buffer.from(shot.data, "base64"));
        console.log(`slide-${i + 1}.png (1280x720)`);
      }
      console.log(`${total} renders in dist/shots`);
    } else {
      await navigate("file://" + join(root, "index.html") + "?print-pdf");
      // reveal's print view duplicates the slides into 1280x720 pages
      await settle(1400);
      const pdf = await cdp.send("Page.printToPDF", {
        printBackground: true,
        preferCSSPageSize: true,
        marginTop: 0,
        marginBottom: 0,
        marginLeft: 0,
        marginRight: 0,
      });
      const out = join(root, "dist", "presentation.pdf");
      mkdirSync(join(root, "dist"), { recursive: true });
      const bytes = Buffer.from(pdf.data, "base64");
      writeFileSync(out, bytes);
      const pages = (bytes.toString("latin1").match(/\/Type\s*\/Page\b/g) || []).length;
      console.log(`dist/presentation.pdf (${pages} pages, ${(bytes.length / 1024).toFixed(0)} Ko)`);
    }
    cdp.close();
  } finally {
    chrome.kill();
  }
}

main().catch((err) => {
  console.error(err.message);
  process.exit(1);
});
