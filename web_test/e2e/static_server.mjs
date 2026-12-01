// A static server for the web build that a test can stop, start again on
// the same port (the same origin, so the service worker stays) and point
// at another build, as a deploy would.

import { createReadStream } from 'node:fs';
import { stat } from 'node:fs/promises';
import { createServer } from 'node:http';
import { extname, join, normalize } from 'node:path';

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.svg': 'image/svg+xml',
};

export class StaticServer {
  constructor(root) {
    this.root = root;
    this.port = 0;
    /// Paths requested since the last `take()`.
    this.requests = [];
    this.server = null;
  }

  get origin() {
    return `http://127.0.0.1:${this.port}`;
  }

  async start() {
    this.server = createServer((request, response) =>
      this.#serve(request, response),
    );
    await new Promise((resolve, reject) => {
      this.server.once('error', reject);
      this.server.listen(this.port, '127.0.0.1', resolve);
    });
    this.port = this.server.address().port;
  }

  /// Stops listening and drops open connections: requests fail at once.
  async stop() {
    const server = this.server;
    this.server = null;
    server.closeAllConnections();
    await new Promise((resolve) => server.close(resolve));
  }

  take() {
    const requests = this.requests;
    this.requests = [];
    return requests;
  }

  async #serve(request, response) {
    const path = decodeURIComponent(new URL(request.url, 'http://x').pathname);
    this.requests.push(path);
    const file = join(this.root, normalize(path === '/' ? '/index.html' : path));
    try {
      if (!(await stat(file)).isFile()) throw new Error('Not a file');
    } catch {
      response.writeHead(404).end();
      return;
    }
    response.writeHead(200, {
      'content-type': TYPES[extname(file)] ?? 'application/octet-stream',
      // As a host should serve an app without hashed file names.
      'cache-control': 'no-cache',
    });
    createReadStream(file).pipe(response);
  }
}
