// This worker must live next to index.html so its scope includes the page.
// GitHub Pages can't set the isolation headers Popcorn needs. Keep normal
// browser networking for everything except the app and its workers.
self.addEventListener("install", event => event.waitUntil(self.skipWaiting()));

self.addEventListener("fetch", event => {
  const { request } = event;
  const url = new URL(request.url);
  const scope = self.registration.scope;
  const page = request.mode === "navigate" &&
    ["", "index.html", "playground", "playground/", "playground/index.html"]
      .some(path => scope + path === url.origin + url.pathname);
  if (!page && !(request.destination === "worker" && url.href.startsWith(scope))) return;

  event.respondWith(isolate(request));
});

async function isolate(request) {
  const response = await fetch(request);
  if (!response.ok) return response;
  const headers = new Headers(response.headers);
  headers.set("Cross-Origin-Opener-Policy", "same-origin");
  headers.set("Cross-Origin-Embedder-Policy", "require-corp");
  return new Response(response.body, { status: response.status, headers });
}
