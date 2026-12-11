// Live reload while editing the deck locally.
// Injected into index.html on the fly by scripts/serve.mjs only;
// never included in the built dist/index.html.
const events = new EventSource("/livereload");
events.onmessage = () => location.reload();
