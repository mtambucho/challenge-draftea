// Runs web/pokedex_sw.js in a Node sandbox with the parts of the service
// worker global scope it uses: `self`, `caches` and `fetch`. The caches
// and the network are in memory and fully controlled by the test.

import { readFileSync } from 'node:fs';
import vm from 'node:vm';

export const SCOPE = 'https://pokedex.test/';
export const SOURCE = readFileSync(
  new URL('../../web/pokedex_sw.js', import.meta.url),
  'utf8',
);

/// The worker source with another VERSION, as a new deploy would ship it.
export function sourceWithVersion(version) {
  const next = SOURCE.replace(
    "const VERSION = 'v1';",
    `const VERSION = '${version}';`,
  );
  if (next === SOURCE) throw new Error('VERSION not found in the worker');
  return next;
}

/// A response as the browser hands it to the worker: `type` and
/// `redirected` cannot be set on a constructed Response, so they are
/// defined on the instance.
export function respond(
  body,
  { status = 200, type = 'basic', redirected = false, url = '' } = {},
) {
  // An opaque response has status 0, which a Response cannot be built with.
  const response = new Response(body, { status: status || 200 });
  Object.defineProperties(response, {
    status: { value: status },
    type: { value: type },
    redirected: { value: redirected },
    url: { value: url },
  });
  return response;
}

/// One cache, keyed by URL, keeping insertion order like `Cache.keys()`.
class MemoryCache {
  constructor() {
    this.entries = new Map();
  }
  static key(request) {
    return typeof request === 'string' ? request : request.url;
  }
  async match(request) {
    const response = this.entries.get(MemoryCache.key(request));
    return response ? response.clone() : undefined;
  }
  async put(request, response) {
    const key = MemoryCache.key(request);
    // Keep the body readable after the worker stores it.
    const body = await response.arrayBuffer();
    this.entries.delete(key);
    this.entries.set(key, new Response(body, { status: response.status }));
  }
  async delete(request) {
    return this.entries.delete(MemoryCache.key(request));
  }
  async keys() {
    return [...this.entries.keys()].map((url) => ({ url }));
  }
  urls() {
    return [...this.entries.keys()];
  }
}

export class MemoryCacheStorage {
  constructor() {
    this.caches = new Map();
  }
  async open(name) {
    if (!this.caches.has(name)) this.caches.set(name, new MemoryCache());
    return this.caches.get(name);
  }
  async keys() {
    return [...this.caches.keys()];
  }
  async delete(name) {
    return this.caches.delete(name);
  }
  /// Synchronous view for assertions.
  names() {
    return [...this.caches.keys()].sort();
  }
  urls(name) {
    return this.caches.get(name)?.urls() ?? [];
  }
}

/// The network: a handler per URL; anything else answers 404. With
/// `offline` every request fails as `fetch` does with no network.
export class FakeNetwork {
  constructor() {
    this.offline = false;
    this.routes = new Map();
    this.requests = [];
  }
  on(url, handler) {
    this.routes.set(url, handler);
    return this;
  }
  fetch = async (rawUrl, init = {}) => {
    // `fetch` never sends the fragment; `init` comes from the worker's
    // realm, so it is copied to compare it with plain objects.
    const url = rawUrl.split('#')[0];
    this.requests.push({ url, init: { ...init } });
    if (this.offline) throw new TypeError('Failed to fetch');
    const handler = this.routes.get(url);
    if (!handler) return respond('', { status: 404 });
    return handler(init);
  };
  /// URLs requested since the last call.
  take() {
    const urls = this.requests.map((r) => r.url);
    this.requests = [];
    return urls;
  }
}

/// Loads a worker [source] over [caches] and [network], as the browser
/// does on install. The worker gets a fresh global scope, like a new
/// worker process; the caches and the network are shared.
export function loadWorker({
  source = SOURCE,
  caches = new MemoryCacheStorage(),
  network = new FakeNetwork(),
} = {}) {
  const listeners = {};
  const calls = { skipWaiting: 0, claim: 0 };
  const self = {
    registration: { scope: SCOPE },
    location: { origin: new URL(SCOPE).origin },
    addEventListener(type, listener) {
      listeners[type] = listener;
    },
    skipWaiting() {
      calls.skipWaiting++;
      return Promise.resolve();
    },
    clients: {
      claim() {
        calls.claim++;
        return Promise.resolve();
      },
    },
  };
  const context = vm.createContext({
    self,
    caches,
    fetch: network.fetch,
    Response,
    URL,
    console,
  });
  vm.runInContext(source, context, { filename: 'pokedex_sw.js' });

  /// Dispatches an extendable event and waits for everything it extends.
  async function dispatch(type, event) {
    const pending = [];
    event.waitUntil = (promise) => pending.push(promise);
    listeners[type](event);
    // Work scheduled with `waitUntil` while those settle is awaited too.
    for (let i = 0; i < pending.length; i++) await pending[i];
  }

  return {
    caches,
    network,
    calls,
    install: () => dispatch('install', {}),
    activate: () => dispatch('activate', {}),
    /// Sends `{type: 'warm', urls}` as the page does.
    warm: (urls) => dispatch('message', { data: { type: 'warm', urls } }),
    /// A fetch from a page. Returns the response the worker answered
    /// with, or null when it let the request go to the network.
    async fetch(url, { mode = 'cors', method = 'GET' } = {}) {
      let answer = null;
      const event = {
        request: { url, mode, method },
        respondWith(promise) {
          answer = promise;
        },
      };
      // The response is read before the stores the worker extended the
      // event with finish, as in a browser; both are awaited.
      const pending = [];
      event.waitUntil = (promise) => pending.push(promise);
      listeners.fetch(event);
      const response = answer === null ? null : await answer;
      for (let i = 0; i < pending.length; i++) await pending[i];
      return response;
    },
  };
}
