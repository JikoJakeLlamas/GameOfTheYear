import assert from 'node:assert/strict';
import { once } from 'node:events';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, test } from 'node:test';
import { brotliCompressSync } from 'node:zlib';
import { WebSocket } from 'ws';
import { Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';

const folder = mkdtempSync(join(tmpdir(), 'llama-web-'));
let game: Game;
let app: ReturnType<typeof createApp>;
let base = '';

before(async () => {
  writeFileSync(join(folder, 'index.html.br'), brotliCompressSync('<script nonce="NONCE">play</script>'));
  writeFileSync(join(folder, 'index.wasm.br'), brotliCompressSync('machine'));
  writeFileSync(join(folder, 'secret.txt'), 'no');
  game = new Game(':memory:');
  app = createApp(game, { webDir: folder });
  app.listen(0, '127.0.0.1');
  await once(app, 'listening');
  base = `http://127.0.0.1:${(app.address() as AddressInfo).port}`;
});
after(() => {
  app.town.close();
  app.close();
  app.closeAllConnections();
  game.close();
  rmSync(folder, { recursive: true });
});

test('the first page is the game, with a new nonce each time', async () => {
  const [one, two] = [await fetch(base + '/'), await fetch(base + '/')];
  const html = await one.text();
  const nonce = /nonce="([^"]+)"/.exec(html)![1];
  assert.notEqual(nonce, 'NONCE');
  assert.ok(one.headers.get('content-security-policy')!.includes(`'nonce-${nonce}'`));
  assert.ok(!(await two.text()).includes(nonce));
});

test('big files come compressed or plain, and only once', async () => {
  const packed = await fetch(base + '/index.wasm', { headers: { 'accept-encoding': 'br' } });
  assert.equal(packed.headers.get('content-encoding'), 'br');
  assert.equal(packed.headers.get('content-type'), 'application/wasm');
  assert.equal(await packed.text(), 'machine');
  const plain = await fetch(base + '/index.wasm', { headers: { 'accept-encoding': 'gzip' } });
  assert.equal(plain.headers.get('content-encoding'), null);
  assert.equal(await plain.text(), 'machine');
  const again = await fetch(base + '/index.wasm', { headers: { 'if-none-match': packed.headers.get('etag')! } });
  assert.equal(again.status, 304);
});

test('nothing else in the folder or outside it is shown', async () => {
  for (const path of ['/secret.txt', '/..%2f..%2fpackage.json', '/index.wasm.br', '/%2e%2e/src/main.ts'])
    assert.equal((await fetch(base + path)).status, 404, path);
});

test('a browser joins the town with its token as a protocol', async () => {
  const token = 'ab'.repeat(32);
  game.register(token, { name: 'Webby', avatar: { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' } });
  const socket = new WebSocket(base.replace('http', 'ws') + '/v1/town', ['llama', token]);
  await once(socket, 'open');
  assert.equal(socket.protocol, 'llama');
  socket.close();
  await once(socket, 'close');
  const stranger = new WebSocket(base.replace('http', 'ws') + '/v1/town', ['llama', '0'.repeat(64)]);
  const [error] = (await once(stranger, 'error')) as [Error];
  assert.match(error.message, /401/);
});
