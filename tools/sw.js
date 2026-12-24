// Cache only same-scope static resources. Never handle mock requests, user
// documents, navigation HTML or remote URLs. The build hashes the JS files.
const base = new URL(self.registration.scope);
const cacheName = "erp-static-" + base.pathname;
const release = "APP_URL";
const version = "UI5_PATH";
const wasm = "WASM_HASH";
self.addEventListener("install", event => event.waitUntil(self.skipWaiting()));
self.addEventListener("activate", event => event.waitUntil((async () => {
  const cache = await caches.open(cacheName);
  for (const request of await cache.keys()) {
    const path = request.url.slice(base.href.length);
    if (path.startsWith("ui5-") && !path.startsWith(version + "/") ||
        path.startsWith("app.js?") && path !== release ||
        path.startsWith("sql-wasm-browser.wasm?") && !path.endsWith(wasm)) {
      await cache.delete(request);
    }
  }
  await self.clients.claim();
})()));

// A first visit starts the preloads before the worker takes control. Copy
// those responses out of the HTTP cache without a second network request.
self.addEventListener("message", event => {
  if (event.data !== "keep-startup") return;
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    const root = version + "/resources/";
    await Promise.all([release, "sql-wasm-browser.wasm", root + "sap-ui-core.js",
      root + "sap/m/library-preload.js", root + "sap/ui/core/library-preload.js"].map(async path => {
      const url = new URL(path, base).href;
      const key = path.endsWith(".wasm") ? url + "?v=" + wasm : url;
      if (await cache.match(key)) return;
      const response = await fetch(url, { mode: "same-origin", cache: "only-if-cached" });
      if (response.ok) await cache.put(key, response);
    }));
  })().catch(() => {}));
});

self.addEventListener("fetch", event => {
  const req = event.request;
  if (req.method !== "GET" || req.mode === "navigate" || !req.url.startsWith(base.href) || req.headers.has("range")) return;
  const path = req.url.slice(base.href.length);
  const sqlite = path === "sql-wasm-browser.wasm";
  if (!sqlite && path !== release && !path.startsWith(version + "/resources/") &&
      !/^(apps|controls)\/[a-z0-9_]+-[0-9a-f]{16}\.js$/.test(path)) return;
  event.respondWith((async () => {
    const key = sqlite ? req.url + "?v=" + wasm : req;
    const cache = await caches.open(cacheName).catch(() => null);
    const cached = await cache?.match(key);
    if (cached) return cached;
    const response = await fetch(req);
    if (response.ok && cache) {
      event.waitUntil(cache.put(key, response.clone()).catch(() => {}));
    }
    return response;
  })());
});
