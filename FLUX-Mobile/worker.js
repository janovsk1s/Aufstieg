/* Cache exactly this release. Old sessions keep their own cache until closed. */
const prefix = 'flux-mobile@' + self.registration.scope + ':';
const release = prefix + '__HASH__';
const files = __FILES__;
const scope = self.registration.scope;
const allowed = new Set(files.map(path => new URL(path, scope).href));
self.addEventListener('install', event => {
  event.waitUntil(caches.open(release).then(cache =>
    cache.addAll(Array.from(allowed, href => new Request(href, {cache:'reload', credentials:'same-origin'})))));
});
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter(k => k.startsWith(prefix) && k !== release).map(k => caches.delete(k)));
    await self.clients.claim();
  })());
});
self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  url.hash = '';
  url.search = '';
  if (url.href === scope) url.pathname += 'index.html';
  if (!allowed.has(url.href)) return;
  event.respondWith((async () => {
    const cache = await caches.open(release);
    const copy = await cache.match(url.href);
    if (copy) return copy;
    const response = await fetch(url.href, {credentials: 'same-origin'});
    if (response.ok && response.type === 'basic') await cache.put(url.href, response.clone());
    return response;
  })());
});
