// Cache only this project's public preview. Never intercept installer or account requests.
const root = self.registration.scope;
const cacheName = "roam-preview-58-native-links";
const absolute = path => new URL(path, root).href;
self.addEventListener("install", event => event.waitUntil((async () => {
  const cache = await caches.open(cacheName);
  const home = await fetch(root, { cache: "reload" });
  if (!home.ok) throw new Error("Preview unavailable");
  const html = await home.clone().text();
  const assets = [...html.matchAll(/(?:href|src)="(\.\/assets\/[^"]+)"/g)].map(m => absolute(m[1]));
  await cache.addAll([...assets, ...["roam.svg", "roam-touch.png", "manifest.webmanifest"].map(absolute)]);
  await cache.put(root, home);
  await self.skipWaiting();
})()));
self.addEventListener("activate", event => event.waitUntil((async () => {
  for (const key of await caches.keys()) {
    if (key.startsWith("roam-preview-") && key !== cacheName) await caches.delete(key);
  }
  await self.clients.claim();
})()));
self.addEventListener("fetch", event => {
  const resource = new URL(event.request.url);
  if (event.request.method !== "GET" || !resource.href.startsWith(root)) return;
  // Installed shortcuts and #app deep links share the same cached HTML.
  resource.hash = "";
  if (event.request.mode === "navigate") resource.search = "";
  const url = resource.href;
  const page = url === root || url === absolute("index.html");
  if (!page && !url.startsWith(absolute("assets/")) &&
      !["roam.svg", "roam-touch.png", "manifest.webmanifest"].map(absolute).includes(url)) return;
  event.respondWith((async () => {
    const cache = await caches.open(cacheName);
    const saved = await cache.match(page ? root : url);
    if (saved && (!page || !self.navigator.onLine)) return saved;
    try {
      const response = await fetch(event.request);
      if (!response.ok && saved && page) return saved;
      if (response.ok && !page) await cache.put(url, response.clone()).catch(() => {});
      return response;
    } catch (error) {
      if (saved) return saved;
      throw error;
    }
  })());
});
