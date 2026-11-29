// アプリの画面部分だけをスマホに保存して、起動を速くします（写真データは毎回サーバーから取得）。
// 画面を更新したら CACHE の番号を上げる → 次に開いたとき新しい画面に切り替わります。
const CACHE = "photo-folder-v10";
const SHELL = ["./", "./index.html", "./config.js", "./manifest.webmanifest",
  "./icons/icon-180.png", "./icons/icon-192.png", "./icons/icon-512.png", "./icons/icon-maskable-512.png",
  "./assets/home.webp", "./assets/bg-detail.webp", "./assets/frame-album.webp", "./assets/frame-favs.webp",
  "./assets/frame-photos.webp", "./assets/part-album-cover.webp", "./assets/part-book0.webp", "./assets/part-book1.webp",
  "./assets/part-book2.webp", "./assets/part-book3.webp", "./assets/part-create-book.webp", "./assets/part-shelf-row.webp", "./assets/part-shelf-row1.webp", "./assets/part-shelf-row2.webp",
  "./assets/scene-add.webp", "./assets/scene-album.webp", "./assets/scene-albums.webp", "./assets/scene-create.webp",
  "./assets/scene-favs.webp", "./assets/scene-photos.webp", "./assets/scene-settings.webp"];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});
self.addEventListener("activate", (e) => {
  e.waitUntil(caches.keys().then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener("fetch", (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== "GET" || url.origin !== location.origin) return;
  // 背景画像は保存済みを優先（軽くするため）。画面（HTML など）は新しい版を優先し、つながらないときだけ保存済みを使う
  if (url.pathname.includes("/assets/")) {
    e.respondWith(caches.match(e.request).then((r) => r || fetch(e.request).then((res) => { const copy = res.clone(); caches.open(CACHE).then((c) => c.put(e.request, copy)); return res; })));
    return;
  }
  e.respondWith(
    fetch(e.request).then((res) => {
      const copy = res.clone();
      caches.open(CACHE).then((c) => c.put(e.request, copy));
      return res;
    }).catch(() => caches.match(e.request).then((r) => r || caches.match("./index.html")))
  );
});
