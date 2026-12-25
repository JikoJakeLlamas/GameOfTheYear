// Lets the game be installed, and shows a friendly page when there is no internet. Everything else goes to the network as
// usual: the browser already keeps the big files, and old copies of them must never meet a newer page.
const STORE = 'offline-1';
const PAGE = '/offline.html';

self.addEventListener('install', (event) => {
  self.skipWaiting();
  event.waitUntil(caches.open(STORE).then((store) => store.addAll([PAGE, '/icon-192.png'])));
});
self.addEventListener('activate', (event) => {
  event.waitUntil(caches.keys().then((names) => Promise.all(names.filter((name) => name !== STORE).map((name) => caches.delete(name)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.mode === 'navigate') event.respondWith(fetch(request).catch(() => caches.match(PAGE)));
  else if (new URL(request.url).pathname === '/icon-192.png') event.respondWith(fetch(request).catch(() => caches.match(request)));
});
