import { defineConfig } from '@playwright/test';

// End-to-end tests of the service worker in Chromium against the release
// build in `build/web_e2e` (see `make test-web-offline`).
export default defineConfig({
  testDir: 'e2e',
  timeout: 90_000,
  // The tests stop and start their own servers: one at a time.
  workers: 1,
  reporter: [['list']],
  use: {
    browserName: 'chromium',
    launchOptions: {
      // No other host resolves: PokéAPI, the image CDN and Google fonts
      // are always unreachable, so only the local server and the service
      // worker decide what loads.
      args: ['--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1'],
    },
  },
});
