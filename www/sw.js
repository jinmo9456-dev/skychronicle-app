// 하늘의 연대기 서비스 워커
// 게임 화면과 서버 통신은 항상 최신으로 가져오고(캐시하지 않음), 아이콘과 오프라인 안내 화면만 저장해요.
// 주소를 "/"로 고정하지 않고 서비스 워커가 놓인 위치(scope)를 기준으로 삼아서, 루트 주소든 하위 폴더든 똑같이 동작해요.
const CACHE = 'sky-static-v4';
const SCOPE = self.registration.scope;
const u = (p) => new URL(p, SCOPE).href;
const OFFLINE = u('offline.html');
const MANIFEST = u('manifest.webmanifest');
const ICONS = u('icons/');
const PRIVACY = u('privacy.html');
const PRECACHE = [OFFLINE, PRIVACY, u('icons/icon-192.png'), u('icons/icon-512.png'), MANIFEST];

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(PRECACHE)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  if (req.mode === 'navigate') {
    e.respondWith(
      fetch(req).catch(() => {
        const isPrivacy = req.url.split('#')[0].split('?')[0] === PRIVACY;
        return (isPrivacy ? caches.match(PRIVACY) : Promise.resolve(null)).then((r) => r || caches.match(OFFLINE));
      })
    );
    return;
  }
  if (req.url === MANIFEST || req.url.startsWith(ICONS)) {
    e.respondWith(caches.match(req).then((r) => r || fetch(req)));
  }
});
