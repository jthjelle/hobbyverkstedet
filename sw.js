// Gjør at siden kan brukes uten nett.
// index.html hentes alltid fra nettet når det går, så nye versjoner kommer av seg selv.
// Øk VERSION når noen av filene i FILES endres.
const VERSION = 'hobbyverkstedet-app-14';
const FILES = [
  'vendor/jspdf/jspdf.umd.min.js',
  'fonts/fredoka.woff2',
  'manifest.webmanifest',
  'icons/icon-192.png',
];
self.addEventListener('install', e => {
  e.waitUntil(caches.open(VERSION).then(c => c.addAll(['./', ...FILES].map(u => new Request(u, { cache: 'reload' })))).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith('hobbyverkstedet-app-') && k !== VERSION).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
// Ny versjon hvis nettet svarer innen fire sekunder, ellers den som er lagret
async function page(e) {
  const c = await caches.open(VERSION);
  const net = fetch(self.registration.scope, { cache: 'no-cache' }).then(async r => { if (r.ok) await c.put('./', r.clone()); return r; });
  e.waitUntil(net.catch(() => {}));
  const saved = await c.match('./');
  if (!saved) return net;
  const late = new Promise(r => setTimeout(r, 4000, saved));
  return Promise.race([net.then(r => r.ok ? r : saved, () => saved), late]);
}
async function extra(e, fresh) {
  const c = await caches.open(VERSION);
  const saved = await c.match(e.request, { ignoreSearch: true });
  if (saved && !fresh) return saved;
  const net = fetch(e.request.url, fresh ? { cache: 'no-cache' } : {}).then(async r => { if (r.ok) await c.put(e.request, r.clone()); return r; });
  if (!saved) return net;
  e.waitUntil(net.catch(() => {}));
  const late = new Promise(r => setTimeout(r, 3000, saved));
  return Promise.race([net.then(r => r.ok ? r : saved, () => saved), late]);
}
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET' || u.origin !== location.origin) return;
  // Lenker som er delt, sender videre til aktiviteten. De må ikke lagres som forsiden.
  if (e.request.mode === 'navigate' && u.pathname.includes('/del/')) return e.respondWith(fetch(e.request).catch(() => {
    const v = (/[?&]v=([a-z0-9-]{1,40})(?:&|$)/.exec(u.search) || [])[1] || (/\/del\/[a-z]+\/([a-z]+)\.html$/.exec(u.pathname) || [])[1];
    return Response.redirect(self.registration.scope + (v && v !== 'index' ? '#' + v : ''));
  }));
  if (e.request.mode === 'navigate') return e.respondWith(page(e));
  // Språkfiler hentes nye når det går. Skriftene til dem lagres første gang de brukes.
  if (/\/(sprak|fonts)\//.test(u.pathname)) return e.respondWith(extra(e, u.pathname.includes('/sprak/')));
  e.respondWith(caches.match(e.request, { ignoreSearch: true }).then(r => r || fetch(e.request)));
});
