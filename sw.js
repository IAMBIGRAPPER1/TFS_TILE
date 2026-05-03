// TFS_TILE Service Worker (Phase 26)
// Cache-first for static assets so the game plays offline after one visit.
// Network-only for /api/* (leaderboard / challenge / overlay / cloud-save) so
// online features always reflect server state when connectivity is available.
//
// Bump CACHE_NAME to force all clients to evict the old cache + re-download.
const CACHE_NAME = 'tfs-tile-v2-cathedral';
const PRECACHE = [
  '/',
  '/index.html',
  '/TFS_TILE.png',
  '/manifest.json',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then((cache) => cache.addAll(PRECACHE).catch(() => {}))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE_NAME).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);

  // API requests: network-only, no cache. If offline, the fetch error bubbles
  // up to the caller (which already pcalls leaderboard/challenge submissions).
  if (url.pathname.startsWith('/api/')) return;

  // Same-origin assets: stale-while-revalidate. Serve cached immediately, then
  // refresh in the background. New deploys land on the next page load.
  if (url.origin === self.location.origin) {
    event.respondWith(
      caches.match(req).then((cached) => {
        const network = fetch(req).then((res) => {
          if (res && res.status === 200) {
            const copy = res.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(req, copy)).catch(() => {});
          }
          return res;
        }).catch(() => cached);
        return cached || network;
      })
    );
    return;
  }

  // Cross-origin (e.g. R2 audio CDN): try network, fall back to cache.
  event.respondWith(
    fetch(req).then((res) => {
      if (res && res.status === 200) {
        const copy = res.clone();
        caches.open(CACHE_NAME).then((cache) => cache.put(req, copy)).catch(() => {});
      }
      return res;
    }).catch(() => caches.match(req))
  );
});
