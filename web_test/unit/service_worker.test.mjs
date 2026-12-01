// Unit tests of web/pokedex_sw.js (spec F3, decision D38): what each
// request gets, what is stored, and how a new build or a new worker
// version replaces what was stored. Run with `node --test web_test/unit`.

import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import {
  FakeNetwork,
  MemoryCacheStorage,
  SCOPE,
  loadWorker,
  respond,
  sourceWithVersion,
} from './harness.mjs';

const SHELL = SCOPE;
const MAIN_JS = `${SCOPE}main.dart.js`;
const ENGINE =
  'https://www.gstatic.com/flutter-canvaskit/abc123/canvaskit.wasm';
const FONT = 'https://fonts.gstatic.com/s/roboto/v1/roboto.woff2';
const SPRITES = 'https://raw.githubusercontent.com/PokeAPI/sprites/master';
const SVG = `${SPRITES}/sprites/pokemon/other/dream-world/25.svg`;
const ARTWORK = `${SPRITES}/sprites/pokemon/other/official-artwork/25.png`;
const ANIMATED = `${SPRITES}/sprites/pokemon/versions/generation-ix/scarlet-violet/25.webp`;
const API = 'https://pokeapi.co/api/v2/pokemon?limit=40&offset=0';

const APP = 'pokedex-app-v1';
const ENGINE_CACHE = 'pokedex-engine-v1';
const FONTS = 'pokedex-fonts-v1';
const IMAGES = 'pokedex-images-v1';

/// A site serving one build: the document and `main.dart.js` say [build].
function site(network, build) {
  return network
    .on(SHELL, () => respond(`<html>${build}</html>`))
    .on(`${SCOPE}index.html`, () => respond(`<html>${build}</html>`))
    .on(MAIN_JS, () => respond(`main ${build}`))
    .on(`${SCOPE}version.json`, () => respond(`{"build":"${build}"}`));
}

/// A worker already installed and active, as after the first visit.
async function activeWorker(options) {
  const worker = loadWorker(options);
  await worker.install();
  await worker.activate();
  return worker;
}

describe('pokedex_sw.js', () => {
  describe('lifecycle', () => {
    it('takes over at once: skips waiting and claims open pages', async () => {
      const worker = await activeWorker();

      assert.equal(worker.calls.skipWaiting, 1);
      assert.equal(worker.calls.claim, 1);
    });

    it('precaches nothing on install', async () => {
      const worker = loadWorker();
      await worker.install();

      assert.deepEqual(worker.network.take(), []);
      assert.deepEqual(worker.caches.names(), []);
    });
  });

  describe('requests it never answers', () => {
    for (const [what, url] of [
      ['PokéAPI data', API],
      ['the animated model of the detail', ANIMATED],
      ['other origins', 'https://example.com/a.png'],
      ['plain http images', SVG.replace('https:', 'http:')],
    ]) {
      it(`lets ${what} go to the network`, async () => {
        const worker = await activeWorker();

        assert.equal(await worker.fetch(url), null);
      });
    }

    it('ignores requests other than GET', async () => {
      const worker = await activeWorker();

      assert.equal(await worker.fetch(MAIN_JS, { method: 'POST' }), null);
    });
  });

  describe('the app (same origin): network first', () => {
    it('serves the network and stores every navigation as the shell', async () => {
      const network = site(new FakeNetwork(), 'A');
      const worker = await activeWorker({ network });

      const page = await worker.fetch(`${SCOPE}#/pokemon/25`, {
        mode: 'navigate',
      });

      assert.equal(await page.text(), '<html>A</html>');
      assert.deepEqual(worker.caches.urls(APP), [SHELL]);
    });

    it('revalidates with the server instead of the HTTP cache', async () => {
      const network = site(new FakeNetwork(), 'A');
      const worker = await activeWorker({ network });

      await worker.fetch(MAIN_JS);

      assert.equal(network.requests[0].init.cache, 'no-cache');
    });

    it('without a network, opens any route from the stored shell', async () => {
      const network = site(new FakeNetwork(), 'A');
      const worker = await activeWorker({ network });
      await worker.fetch(SCOPE, { mode: 'navigate' });
      await worker.fetch(MAIN_JS);

      network.offline = true;

      const page = await worker.fetch(`${SCOPE}index.html#/pokemon/25`, {
        mode: 'navigate',
      });
      assert.equal(await page.text(), '<html>A</html>');
      assert.equal(await (await worker.fetch(MAIN_JS)).text(), 'main A');
    });

    it('without a network and nothing stored, fails as the network does', async () => {
      const network = new FakeNetwork();
      network.offline = true;
      const worker = await activeWorker({ network });

      await assert.rejects(worker.fetch(MAIN_JS), TypeError);
    });

    it('uses the stored copy when the server answers 5xx', async () => {
      const network = site(new FakeNetwork(), 'A');
      const worker = await activeWorker({ network });
      await worker.fetch(MAIN_JS);

      network.on(MAIN_JS, () => respond('down', { status: 503 }));

      assert.equal(await (await worker.fetch(MAIN_JS)).text(), 'main A');
    });

    it('does not store errors', async () => {
      const network = new FakeNetwork().on(MAIN_JS, () =>
        respond('missing', { status: 404 }),
      );
      const worker = await activeWorker({ network });

      const response = await worker.fetch(MAIN_JS);

      assert.equal(response.status, 404);
      assert.deepEqual(worker.caches.urls(APP), []);
    });

    it('opening another file of the site does not replace the shell', async () => {
      const network = site(new FakeNetwork(), 'A');
      const worker = await activeWorker({ network });
      await worker.fetch(SCOPE, { mode: 'navigate' });

      await worker.fetch(`${SCOPE}version.json`, { mode: 'navigate' });
      network.offline = true;

      const page = await worker.fetch(SCOPE, { mode: 'navigate' });
      assert.equal(await page.text(), '<html>A</html>');
    });

    it('hands a redirected navigation back to the browser', async () => {
      const network = new FakeNetwork().on(`${SCOPE}index.html`, () =>
        respond('<html>A</html>', { redirected: true, url: SCOPE }),
      );
      const worker = await activeWorker({ network });

      const response = await worker.fetch(`${SCOPE}index.html`, {
        mode: 'navigate',
      });

      assert.equal(response.status, 302);
      assert.equal(response.headers.get('location'), SCOPE);
      assert.deepEqual(worker.caches.urls(APP), []);
    });
  });

  describe('engine, fonts and images: cache first', () => {
    for (const [what, url, cache] of [
      ['the Flutter engine', ENGINE, ENGINE_CACHE],
      ['a fallback font', FONT, FONTS],
      ['the list SVG', SVG, IMAGES],
      ['the official artwork', ARTWORK, IMAGES],
    ]) {
      it(`stores ${what} and then serves it without the network`, async () => {
        const network = new FakeNetwork().on(url, () =>
          respond('bytes', { type: 'cors' }),
        );
        const worker = await activeWorker({ network });

        await worker.fetch(url);
        network.offline = true;
        const again = await worker.fetch(url);

        assert.equal(await again.text(), 'bytes');
        assert.deepEqual(worker.caches.urls(cache), [url]);
        assert.deepEqual(network.take(), [url]);
      });
    }

    it('asks other origins with CORS and without credentials', async () => {
      const network = new FakeNetwork().on(SVG, () =>
        respond('svg', { type: 'cors' }),
      );
      const worker = await activeWorker({ network });

      await worker.fetch(SVG);

      assert.deepEqual(network.requests[0].init, {
        mode: 'cors',
        credentials: 'omit',
      });
    });

    it('does not store a missing image or an opaque response', async () => {
      const network = new FakeNetwork()
        .on(ARTWORK, () => respond('', { status: 404, type: 'cors' }))
        .on(SVG, () => respond('', { status: 0, type: 'opaque' }));
      const worker = await activeWorker({ network });

      await worker.fetch(ARTWORK);
      await worker.fetch(SVG);

      assert.deepEqual(worker.caches.urls(IMAGES), []);
    });

    it('keeps about 2,000 images, deleting the oldest first', async () => {
      const network = new FakeNetwork();
      const url = (id) => `${SPRITES}/sprites/pokemon/other/dream-world/${id}.svg`;
      for (let id = 1; id <= 2100; id++) {
        network.on(url(id), () => respond('svg', { type: 'cors' }));
      }
      const worker = await activeWorker({ network });

      for (let id = 1; id <= 2100; id++) await worker.fetch(url(id));

      const stored = worker.caches.urls(IMAGES);
      // Trimmed every 50 writes, so up to 49 over the target.
      assert.ok(stored.length >= 2000 && stored.length < 2050, `${stored.length}`);
      assert.equal(stored.at(-1), url(2100));
      assert.ok(!stored.includes(url(1)));
    });

    it('the first write after the worker restarts trims too', async () => {
      const caches = new MemoryCacheStorage();
      const network = new FakeNetwork();
      const url = (id) => `${SPRITES}/sprites/pokemon/other/dream-world/${id}.svg`;
      for (let id = 1; id <= 2010; id++) {
        network.on(url(id), () => respond('svg', { type: 'cors' }));
      }
      const before = await activeWorker({ caches, network });
      for (let id = 1; id <= 2009; id++) await before.fetch(url(id));

      // The browser stops the idle worker; a new one starts without counts.
      const after = loadWorker({ caches, network });
      await after.fetch(url(2010));

      assert.equal(caches.urls(IMAGES).length, 2000);
    });
  });

  describe('first visit: the page sends what it already loaded', () => {
    it('stores the app, the engine and the images, never the API', async () => {
      const network = site(new FakeNetwork(), 'A')
        .on(ENGINE, () => respond('engine', { type: 'cors' }))
        .on(SVG, () => respond('svg', { type: 'cors' }));
      const worker = await activeWorker({ network });

      await worker.warm([`${SCOPE}#/`, MAIN_JS, ENGINE, SVG, API]);

      assert.deepEqual(worker.caches.urls(APP), [SHELL, MAIN_JS]);
      assert.deepEqual(worker.caches.urls(ENGINE_CACHE), [ENGINE]);
      assert.deepEqual(worker.caches.urls(IMAGES), [SVG]);
      assert.ok(!network.take().includes(API));
    });

    it('does not ask again for what is already stored', async () => {
      const network = site(new FakeNetwork(), 'A');
      const worker = await activeWorker({ network });
      await worker.warm([MAIN_JS]);
      network.take();

      await worker.warm([MAIN_JS]);

      assert.deepEqual(network.take(), []);
    });

    it('ignores other messages', async () => {
      const worker = await activeWorker();

      await worker.warm('not a list');

      assert.deepEqual(worker.network.take(), []);
    });
  });

  describe('updates', () => {
    it('a new build replaces the stored app on the next online visit', async () => {
      const network = site(new FakeNetwork(), 'A');
      const worker = await activeWorker({ network });
      await worker.fetch(SCOPE, { mode: 'navigate' });
      await worker.fetch(MAIN_JS);

      site(network, 'B');
      const online = await worker.fetch(SCOPE, { mode: 'navigate' });
      await worker.fetch(MAIN_JS);
      network.offline = true;
      const offline = await worker.fetch(SCOPE, { mode: 'navigate' });

      assert.equal(await online.text(), '<html>B</html>');
      assert.equal(await offline.text(), '<html>B</html>');
      assert.equal(await (await worker.fetch(MAIN_JS)).text(), 'main B');
    });

    it('a new worker VERSION deletes the old caches and only those', async () => {
      const caches = new MemoryCacheStorage();
      const network = site(new FakeNetwork(), 'A')
        .on(ENGINE, () => respond('engine', { type: 'cors' }))
        .on(SVG, () => respond('svg', { type: 'cors' }));
      const v1 = await activeWorker({ caches, network });
      await v1.warm([SCOPE, MAIN_JS, ENGINE, SVG]);
      await caches.open('another-app-cache');

      const v2 = await activeWorker({
        source: sourceWithVersion('v2'),
        caches,
        network,
      });

      // `activate` opens the v2 image and font caches to trim them, empty.
      assert.deepEqual(
        caches.names().filter((name) => !name.endsWith('-v2')),
        ['another-app-cache'],
      );
      assert.deepEqual(caches.urls('pokedex-images-v2'), []);
      assert.equal(v2.calls.skipWaiting, 1);
      assert.equal(v2.calls.claim, 1);
    });

    it('after a VERSION bump, the page warms the new caches and the app opens offline', async () => {
      const caches = new MemoryCacheStorage();
      const network = site(new FakeNetwork(), 'A').on(ENGINE, () =>
        respond('engine', { type: 'cors' }),
      );
      const v1 = await activeWorker({ caches, network });
      await v1.warm([SCOPE, MAIN_JS, ENGINE]);

      site(network, 'B');
      const v2 = await activeWorker({
        source: sourceWithVersion('v2'),
        caches,
        network,
      });
      // `controllerchange` in flutter_bootstrap.js sends what the page loaded.
      await v2.warm([SCOPE, MAIN_JS, ENGINE]);
      network.offline = true;

      assert.ok(!caches.names().some((name) => name.endsWith('-v1')));
      assert.deepEqual(caches.urls('pokedex-app-v2'), [SHELL, MAIN_JS]);
      const page = await v2.fetch(SCOPE, { mode: 'navigate' });
      assert.equal(await page.text(), '<html>B</html>');
      assert.equal(await (await v2.fetch(ENGINE)).text(), 'engine');
    });
  });
});
