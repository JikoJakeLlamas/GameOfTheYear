import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';

test('behind a proxy each visitor has their own limit, and the health check has none', async () => {
  const app = createApp(new Game(':memory:'), { ipHeader: 'CF-Connecting-IP' });
  await new Promise<void>((done) => app.listen(0, '127.0.0.1', done));
  const base = `http://127.0.0.1:${(app.address() as AddressInfo).port}`;
  const ask = async (path: string, ip: string, forwarded = '9.9.9.9') => (await fetch(base + path, { headers: { 'cf-connecting-ip': ip, 'x-forwarded-for': forwarded } })).status;
  // Changing X-Forwarded-For does not get around the limit.
  const many = await Promise.all(Array.from({ length: 90 }, (_, i) => ask('/v1/auth/config', '1.1.1.1', `8.8.8.${i}`)));
  assert.ok(many.includes(429));
  assert.equal(await ask('/v1/auth/config', '2.2.2.2'), 200);
  assert.ok((await Promise.all(Array.from({ length: 90 }, () => ask('/health', '3.3.3.3')))).every((status) => status === 200));
  app.town.close();
  app.closeAllConnections();
  app.close();
});
