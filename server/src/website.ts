import { createHash } from 'node:crypto';
import { createReadStream, existsSync, readdirSync, readFileSync } from 'node:fs';
import type { IncomingMessage, ServerResponse } from 'node:http';
import { join } from 'node:path';
import { pipeline } from 'node:stream';
import { brotliDecompressSync, createBrotliDecompress } from 'node:zlib';

const TYPES: Record<string, string> = { html: 'text/html; charset=utf-8', js: 'text/javascript; charset=utf-8', wasm: 'application/wasm', pck: 'application/octet-stream', png: 'image/png', jpg: 'image/jpeg', webmanifest: 'application/manifest+json' };

/** The game for the browser, made by build-web.bat. Its big files are stored compressed. */
export class Website {
  private files = new Map<string, { path: string; packed: boolean; type: string; etag: string }>();
  private page = '';

  constructor(folder: string) {
    if (!existsSync(folder)) return;
    for (const file of readdirSync(folder)) {
      const packed = file.endsWith('.br');
      const name = packed ? file.slice(0, -3) : file;
      const type = TYPES[name.split('.').at(-1)!];
      const path = join(folder, file);
      if (!type) continue;
      const bytes = readFileSync(path);
      if (name === 'index.html') this.page = (packed ? brotliDecompressSync(bytes) : bytes).toString('utf8');
      else this.files.set('/' + name, { path, packed, type, etag: `"${createHash('sha256').update(bytes).digest('base64url').slice(0, 22)}"` });
    }
  }

  /** Only names found at the start are answered, so no path can lead elsewhere. False when it is not one of them. */
  serve(req: IncomingMessage, res: ServerResponse, path: string): boolean {
    if ((req.method !== 'GET' && req.method !== 'HEAD') || !this.page) return false;
    if (path === '/') {
      const nonce = createHash('sha256').update(crypto.randomUUID()).digest('base64');
      res
        .writeHead(200, {
          'content-type': TYPES.html,
          'cache-control': 'no-cache',
          'referrer-policy': 'no-referrer',
          'x-content-type-options': 'nosniff',
          'content-security-policy': `default-src 'none'; connect-src 'self' ws: wss: blob: data:; img-src 'self' blob: data:; media-src 'self' blob: data:; style-src 'nonce-${nonce}' 'unsafe-inline'; style-src-attr 'unsafe-inline'; script-src 'self' 'nonce-${nonce}' 'wasm-unsafe-eval' blob:; worker-src 'self' blob:; manifest-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'`,
        })
        .end(this.page.replaceAll('NONCE', nonce));
      return true;
    }
    const file = this.files.get(path);
    if (!file) return false;
    // Asked about each time, but only sent again when the game changed.
    const headers: Record<string, string> = { 'content-type': file.type, 'cache-control': 'no-cache', etag: file.etag, vary: 'accept-encoding', 'x-content-type-options': 'nosniff' };
    if (req.headers['if-none-match']?.replace('W/', '') === file.etag) {
      res.writeHead(304, headers).end();
      return true;
    }
    const takesPacked = /\bbr\b/.test(String(req.headers['accept-encoding'] ?? ''));
    if (file.packed && takesPacked) headers['content-encoding'] = 'br';
    res.writeHead(200, headers);
    if (req.method === 'HEAD') {
      res.end();
      return true;
    }
    const gone = () => {}; // the visitor closed the page
    if (file.packed && !takesPacked) pipeline(createReadStream(file.path), createBrotliDecompress(), res, gone);
    else pipeline(createReadStream(file.path), res, gone);
    return true;
  }
}
