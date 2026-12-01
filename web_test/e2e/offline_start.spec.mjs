// The promise of spec F3 on Web: after one visit with a network, the app
// starts without one, also on the URL of a detail; and a new deploy, of the
// app or of the service worker, replaces what was stored. Real Chromium,
// release build, the real web/pokedex_sw.js and web/flutter_bootstrap.js.

import { cp, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { expect, test } from '@playwright/test';

import { StaticServer } from './static_server.mjs';

const BUILD = new URL('../../build/web_e2e/', import.meta.url).pathname;

/// Records the first frame Flutter draws, the proof that the app started.
async function trackFirstFrame(context) {
  await context.addInitScript(() => {
    window.__firstFrame = new Promise((resolve) =>
      window.addEventListener('flutter-first-frame', () => resolve(true), {
        once: true,
      }),
    );
  });
}

async function expectAppStarted(page) {
  await expect
    .poll(() => page.evaluate(() => window.__firstFrame), { timeout: 30_000 })
    .toBe(true);
}

/// Waits until the worker controls the page and has stored what the app
/// needs to start: the shell, the Dart code and the engine.
async function waitUntilStored(page, version = 'v1') {
  await page.waitForFunction(() => navigator.serviceWorker.controller !== null);
  await expect
    .poll(
      () =>
        page.evaluate(async (version) => {
          const cache = await caches.open(`pokedex-app-${version}`);
          const paths = (await cache.keys()).map((r) => new URL(r.url).pathname);
          // The engine path depends on the browser
          // (`canvaskit/chromium/` in Chromium): match the file name.
          return ['/', '/main.dart.js', '/canvaskit.wasm'].every((file) =>
            paths.some((path) => (file === '/' ? path === '/' : path.endsWith(file))),
          );
        }, version),
      { timeout: 30_000 },
    )
    .toBe(true);
}

/// A copy of the build with [change] applied to it: a new deploy.
async function deploy(change) {
  const root = await mkdtemp(join(tmpdir(), 'pokedex-deploy-'));
  await cp(BUILD, root, { recursive: true });
  await change(root);
  return root;
}

async function edit(root, file, replace) {
  const path = join(root, file);
  const before = await readFile(path, 'utf8');
  const after = replace(before);
  if (after === before) throw new Error(`Nothing changed in ${file}`);
  await writeFile(path, after);
}

const markBuild = (build) => (root) =>
  edit(root, 'index.html', (html) =>
    html.replace('<head>', `<head>\n  <meta name="build" content="${build}">`),
  );

const buildOf = (page) =>
  page.evaluate(
    () => document.querySelector('meta[name="build"]')?.content ?? null,
  );

let server;
const deploys = [];

test.beforeEach(async ({ context }) => {
  server = new StaticServer(BUILD);
  await server.start();
  await trackFirstFrame(context);
});

test.afterEach(async () => {
  if (server.server) await server.stop();
  await Promise.all(deploys.splice(0).map((d) => rm(d, { recursive: true })));
});

test('after one visit, the app starts with the server down', async ({
  page,
  context,
}) => {
  await page.goto(`${server.origin}/`);
  await expectAppStarted(page);
  await waitUntilStored(page);

  await server.stop();
  await page.reload();
  await expectAppStarted(page);

  // A detail URL in a new tab: every route is the same stored document.
  const detail = await context.newPage();
  const fromWorker = [];
  detail.on('response', (response) => {
    if (response.url().startsWith(server.origin)) {
      fromWorker.push(response.fromServiceWorker());
    }
  });
  await detail.goto(`${server.origin}/#/pokemon/25`);
  await expectAppStarted(detail);
  expect(fromWorker.length).toBeGreaterThan(0);
  expect(fromWorker.every(Boolean)).toBe(true);
});

test('a new build is served online and kept for the next offline start', async ({
  page,
}) => {
  await page.goto(`${server.origin}/`);
  await expectAppStarted(page);
  await waitUntilStored(page);
  expect(await buildOf(page)).toBeNull();

  const root = await deploy(markBuild('B'));
  deploys.push(root);
  server.root = root;
  await page.reload();
  await expectAppStarted(page);
  expect(await buildOf(page)).toBe('B');

  await server.stop();
  await page.reload();
  await expectAppStarted(page);
  expect(await buildOf(page)).toBe('B');
});

test('a new worker VERSION replaces the caches and still starts offline', async ({
  page,
}) => {
  await page.goto(`${server.origin}/`);
  await expectAppStarted(page);
  await waitUntilStored(page, 'v1');

  const root = await deploy((root) =>
    edit(root, 'pokedex_sw.js', (js) =>
      js.replace("const VERSION = 'v1';", "const VERSION = 'v2';"),
    ),
  );
  deploys.push(root);
  server.root = root;
  // The browser checks the worker script on navigation and installs the
  // new one; it takes over the page at once.
  await page.reload();
  await expectAppStarted(page);
  await waitUntilStored(page, 'v2');
  // `activate` deletes the old caches while the page keeps loading: wait
  // for it. An old cache that came back (a write of the old worker after
  // the deletion) would never go and fail here.
  await expect
    .poll(
      async () =>
        (await page.evaluate(() => caches.keys())).filter((name) =>
          name.endsWith('-v1'),
        ),
      { timeout: 15_000 },
    )
    .toEqual([]);

  await server.stop();
  await page.reload();
  await expectAppStarted(page);
});
