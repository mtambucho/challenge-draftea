'use strict';

// Service worker of the Pokédex (spec F3, decision D38). Written by hand:
// the Flutter build no longer ships one that keeps the app for offline use.
//
// What it keeps, so the app can be opened or reloaded with no network:
//  - the app itself (same origin): network-first, cache as fallback;
//  - the rendering engine Flutter downloads from gstatic.com: cache-first;
//  - the Pokémon images already seen: cache-first, capped.
// What it never touches: pokeapi.co. The data is cached by the repository
// (IndexedDB), with its own TTL and validation.
//
// How a new version reaches the user:
//  - A new build of the app needs nothing here. The app files are
//    network-first and revalidated against the server, so an online visit
//    always gets the deployed build and stores it for the next offline one.
//  - A new version of THIS file: the browser fetches it again on every
//    navigation and compares it byte by byte. If it changed, the new worker
//    installs, skips the wait and claims the open tabs at once. That is
//    safe because the caches hold plain responses, not a build manifest.
//  - Bump VERSION only when the cached content must be thrown away (a new
//    strategy, a new Flutter engine): `activate` deletes every cache of
//    this app that does not carry the current version.

const VERSION = 'v1';
const PREFIX = 'pokedex-';
const APP_CACHE = `${PREFIX}app-${VERSION}`;
const ENGINE_CACHE = `${PREFIX}engine-${VERSION}`;
const FONT_CACHE = `${PREFIX}fonts-${VERSION}`;
const IMAGE_CACHE = `${PREFIX}images-${VERSION}`;
const CURRENT_CACHES = [APP_CACHE, ENGINE_CACHE, FONT_CACHE, IMAGE_CACHE];

// Same limit as the image cache on iOS and Android (decision D18).
const MAX_IMAGES = 2000;
// Fallback fonts have their own cache and cap, so they can never push the
// engine out. The engine cache has no cap: it is a handful of files per
// Flutter version, and a VERSION bump clears it.
const MAX_FONTS = 40;
// Looking at every key on each write is wasteful: trim once per batch. The
// browser stops an idle worker and this counter starts over, so the first
// write after each start also trims (see `store`).
const TRIM_EVERY = 50;
const NO_LIMIT = Infinity;

// Navigations are stored under one key: with hash URLs (decision D9) every
// route is the same document.
const SHELL_URL = self.registration.scope;

const writesSinceTrim = new Map();

self.addEventListener('install', () => {
  // Nothing is precached: the page sends what it already loaded (see
  // `warm`), so there is no file list to keep in sync with the build.
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const names = await caches.keys();
      await Promise.all(
        names
          .filter((n) => n.startsWith(PREFIX) && !CURRENT_CACHES.includes(n))
          .map((n) => caches.delete(n)),
      );
      await trim(IMAGE_CACHE, MAX_IMAGES);
      await trim(FONT_CACHE, MAX_FONTS);
      await self.clients.claim();
    })(),
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;

  const kind = kindOf(request.url);
  if (kind === 'app') {
    event.respondWith(networkFirst(event));
  } else if (kind === 'engine') {
    event.respondWith(cacheFirst(event, ENGINE_CACHE, NO_LIMIT));
  } else if (kind === 'font') {
    event.respondWith(cacheFirst(event, FONT_CACHE, MAX_FONTS));
  } else if (kind === 'image') {
    event.respondWith(cacheFirst(event, IMAGE_CACHE, MAX_IMAGES));
  }
  // Anything else, pokeapi.co included, goes to the network untouched.
});

// On the first visit the page loads before this worker controls it, so
// those requests never reach `fetch`. The page sends their URLs and they
// are stored here; most come straight from the browser HTTP cache.
self.addEventListener('message', (event) => {
  const data = event.data;
  if (!data || data.type !== 'warm' || !Array.isArray(data.urls)) return;
  event.waitUntil(Promise.all(data.urls.map(warm)));
});

/// Which strategy a URL gets: 'app', 'engine', 'font', 'image' or null
/// (none).
function kindOf(rawUrl) {
  let url;
  try {
    url = new URL(rawUrl);
  } catch (_) {
    return null;
  }
  if (url.origin === self.location.origin) return 'app';
  if (url.protocol !== 'https:') return null;
  if (
    url.hostname === 'www.gstatic.com' &&
    url.pathname.startsWith('/flutter-canvaskit/')
  ) {
    return 'engine';
  }
  // Fallback fonts Flutter downloads when a glyph is missing.
  if (url.hostname === 'fonts.gstatic.com') return 'font';
  if (
    url.hostname === 'raw.githubusercontent.com' &&
    url.pathname.startsWith('/PokeAPI/sprites/') &&
    // The animated models of the detail (1 to 3 MB) are never saved: without
    // a network the detail shows the saved artwork instead (decision D46).
    !url.pathname.endsWith('.webp')
  ) {
    return 'image';
  }
  return null;
}

/// Same origin: the server wins when it answers well; the cache covers
/// the case with no network and a server error (5xx), such as a deploy in
/// progress. `no-cache` revalidates against the server instead of trusting
/// the browser HTTP cache, so a new build is seen at once.
async function networkFirst(event) {
  const request = event.request;
  const isNavigation = request.mode === 'navigate';
  // Only the app document is the shell. Opening another file of the site
  // in the address bar (`/version.json`) must not replace it.
  const key = isNavigation && isShell(request.url) ? SHELL_URL : request.url;
  const cache = await caches.open(APP_CACHE);
  let response;
  try {
    response = await fetch(request.url, {
      cache: 'no-cache',
      credentials: 'same-origin',
    });
  } catch (error) {
    const cached = await cache.match(key);
    if (cached) return cached;
    throw error;
  }
  if (response.redirected) {
    // A navigation cannot be answered with a followed redirect: hand the
    // redirect back so the browser navigates to the final URL itself.
    return isNavigation ? Response.redirect(response.url, 302) : response;
  }
  if (response.status >= 500) {
    return (await cache.match(key)) || response;
  }
  if (isStorable(response)) {
    event.waitUntil(cache.put(key, response.clone()).catch(() => {}));
  }
  return response;
}

/// Other origins with content that does not change under the same URL.
/// The request is repeated with CORS so the response is never opaque: its
/// status can be checked and it does not take padded quota.
async function cacheFirst(event, cacheName, maxEntries) {
  const url = event.request.url;
  const cache = await caches.open(cacheName);
  const cached = await cache.match(url);
  if (cached) return cached;

  const response = await fetch(url, { mode: 'cors', credentials: 'omit' });
  if (isStorable(response)) {
    event.waitUntil(store(cacheName, maxEntries, url, response.clone()));
  }
  return response;
}

async function warm(url) {
  const kind = kindOf(url);
  if (kind === null) return;
  try {
    if (kind === 'app') {
      const cache = await caches.open(APP_CACHE);
      const key = isShell(url) ? SHELL_URL : url;
      if (await cache.match(key)) return;
      const response = await fetch(url, { credentials: 'same-origin' });
      if (isStorable(response) && !response.redirected) {
        await cache.put(key, response);
      }
      return;
    }
    const [cacheName, max] = {
      engine: [ENGINE_CACHE, NO_LIMIT],
      font: [FONT_CACHE, MAX_FONTS],
      image: [IMAGE_CACHE, MAX_IMAGES],
    }[kind];
    const cache = await caches.open(cacheName);
    if (await cache.match(url)) return;
    const response = await fetch(url, { mode: 'cors', credentials: 'omit' });
    if (isStorable(response)) await store(cacheName, max, url, response);
  } catch (_) {
    // Best effort: a resource that cannot be fetched now is stored the
    // next time the app asks for it.
  }
}

function isShell(rawUrl) {
  const url = new URL(rawUrl);
  url.hash = '';
  url.search = '';
  return url.href === SHELL_URL || url.href === `${SHELL_URL}index.html`;
}

/// Only complete, successful, readable responses are stored: no errors
/// (a Pokémon without artwork answers 404), no partial content, no opaque
/// responses.
function isStorable(response) {
  return (
    response.status === 200 &&
    (response.type === 'basic' || response.type === 'cors')
  );
}

async function store(cacheName, maxEntries, url, response) {
  try {
    const cache = await caches.open(cacheName);
    await cache.put(url, response);
    if (maxEntries === NO_LIMIT) return;
    // No count yet means the worker has just started: trim on that write
    // too, or a worker that is stopped between small batches never would.
    const previous = writesSinceTrim.get(cacheName);
    const writes = previous === undefined ? TRIM_EVERY : previous + 1;
    if (writes >= TRIM_EVERY) {
      writesSinceTrim.set(cacheName, 0);
      await trim(cacheName, maxEntries);
    } else {
      writesSinceTrim.set(cacheName, writes);
    }
  } catch (_) {
    // Storage full or unavailable: the response was already served.
  }
}

/// Deletes the oldest entries over the limit. `keys()` lists them in the
/// order they were stored, so the first ones are the oldest.
async function trim(cacheName, maxEntries) {
  const cache = await caches.open(cacheName);
  const keys = await cache.keys();
  const excess = keys.length - maxEntries;
  for (let i = 0; i < excess; i++) {
    await cache.delete(keys[i]);
  }
}
