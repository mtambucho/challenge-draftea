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
const IMAGE_CACHE = `${PREFIX}images-${VERSION}`;
const CURRENT_CACHES = [APP_CACHE, ENGINE_CACHE, IMAGE_CACHE];

// Same limit as the image cache on iOS and Android (decision D18).
const MAX_IMAGES = 2000;
// One engine build is a handful of files; the cap only stops old engine
// builds from piling up between VERSION bumps.
const MAX_ENGINE_FILES = 40;
// Looking at every key on each write is wasteful: trim once per batch.
const TRIM_EVERY = 50;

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
      await trim(ENGINE_CACHE, MAX_ENGINE_FILES);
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
    event.respondWith(cacheFirst(event, ENGINE_CACHE, MAX_ENGINE_FILES));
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

/// Which strategy a URL gets: 'app', 'engine', 'image' or null (none).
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
  if (url.hostname === 'fonts.gstatic.com') return 'engine';
  if (
    url.hostname === 'raw.githubusercontent.com' &&
    url.pathname.startsWith('/PokeAPI/sprites/')
  ) {
    return 'image';
  }
  return null;
}

/// Same origin: the server wins when it answers; the cache covers the
/// case with no network. `no-cache` revalidates against the server instead
/// of trusting the browser HTTP cache, so a new build is seen at once.
async function networkFirst(event) {
  const request = event.request;
  const isNavigation = request.mode === 'navigate';
  const key = isNavigation ? SHELL_URL : request.url;
  const cache = await caches.open(APP_CACHE);
  try {
    const response = await fetch(request.url, {
      cache: 'no-cache',
      credentials: 'same-origin',
    });
    if (isStorable(response) && !response.redirected) {
      event.waitUntil(cache.put(key, response.clone()).catch(() => {}));
    }
    return response;
  } catch (error) {
    const cached = await cache.match(key);
    if (cached) return cached;
    throw error;
  }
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
    const cacheName = kind === 'engine' ? ENGINE_CACHE : IMAGE_CACHE;
    const max = kind === 'engine' ? MAX_ENGINE_FILES : MAX_IMAGES;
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
    const writes = (writesSinceTrim.get(cacheName) || 0) + 1;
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
