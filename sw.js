/* Pood Pen service worker: the app opens even with a weak or no signal.
   - App files: try the network first (so updates arrive), fall back to the saved copy after 4 s.
   - Audio: saved on the phone the first time it plays, then played from the phone (saves mobile data).
   - Supabase and any other site: not touched. */
const SHELL = "pp-shell-v1", AUDIO = "pp-audio-v1";
const CORE = ["./", "index.html", "config.js", "data.js", "lessons-m1.js", "lessons-m2.js", "lessons-m3.js", "lessons-m4.js",
  "fe.js", "ui.js", "manifest.webmanifest", "icons/icon-192.png", "icons/apple-touch-icon.png",
  "fonts/anuphan-thai-400-normal.woff2", "fonts/anuphan-thai-600-normal.woff2", "fonts/anuphan-thai-700-normal.woff2",
  "fonts/anuphan-latin-400-normal.woff2", "fonts/anuphan-latin-600-normal.woff2", "fonts/anuphan-latin-700-normal.woff2",
  "fonts/noto-sans-myanmar-myanmar-400-normal.woff2", "fonts/noto-sans-myanmar-myanmar-600-normal.woff2"];

self.addEventListener("install", e => {
  e.waitUntil(caches.open(SHELL).then(c => Promise.all(CORE.map(u => c.add(new Request(u, {cache: "reload"})).catch(() => {})))).then(() => self.skipWaiting()));
});
self.addEventListener("activate", e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== SHELL && k !== AUDIO).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});

function networkFirst(req) {
  return new Promise(resolve => {
    let done = false;
    const fromCache = () => caches.match(req, {ignoreSearch: true}).then(r => r || caches.match("index.html"));
    const timer = setTimeout(() => fromCache().then(r => { if (r && !done) { done = true; resolve(r); } }), 4000);
    fetch(req).then(res => {
      if (res && res.ok) { const copy = res.clone(); caches.open(SHELL).then(c => c.put(req, copy)); }
      clearTimeout(timer); if (!done) { done = true; resolve(res); }
    }).catch(() => { clearTimeout(timer); fromCache().then(r => { if (!done) { done = true; resolve(r || Response.error()); } }); });
  });
}
function audioFirst(req) {
  return caches.open(AUDIO).then(c => c.match(req).then(hit => hit || fetch(req).then(res => {
    if (res && res.ok) c.put(req, res.clone());
    return res;
  })));
}
self.addEventListener("fetch", e => {
  const req = e.request; if (req.method !== "GET") return;
  const url = new URL(req.url); if (url.origin !== self.location.origin) return;
  if (/\/audio\/[^/]+\.mp3$/.test(url.pathname)) { if (req.headers.has("range")) return; return e.respondWith(audioFirst(req)); }
  if (/\/hr\.html$|\/recorder\.html$|xlsx|jszip/.test(url.pathname)) return;   // HR tools: always online
  e.respondWith(networkFirst(req));
});
