// Offline cache: the whole app is static, so precache everything.
const CACHE = 'brickverse-v2';
const FILES = ['./', 'index.html', 'manifest.webmanifest', 'css/base.css', 'css/eras.css',
  'js/data.js', 'js/art.js', 'js/sim.js', 'js/app.js', 'js/play.js', 'js/live.js', 'js/liveviews.js',
  'icons/icon-192.png', 'icons/icon-512.png', 'icons/icon-maskable-512.png'];
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES))); self.skipWaiting(); });
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))));
  self.clients.claim();
});
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return; // never cache live API data
  // network first so updates show up, cache as offline fallback
  e.respondWith(fetch(e.request).then(r => {
    const copy = r.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return r;
  }).catch(() => caches.match(e.request, { ignoreSearch: true })));
});
