import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { createServer } from 'node:http';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';
import { createPayments } from '../src/payments.ts';

const SECRET = 'whsk_for_tests';
const token = 'a'.repeat(64);
const address = (server: { address(): unknown }) => `http://127.0.0.1:${(server.address() as AddressInfo).port}`;

/** A pretend PayMongo with the shapes from its docs, and the game's server next to it. */
async function setup(t: { after(fn: () => void): void }, options: { linked?: boolean; closed?: boolean } = {}) {
  const sessions = new Map<string, any>();
  const asked: any[] = [];
  let down = false;
  const bank = createServer(async (req, res) => {
    let body = '';
    for await (const chunk of req) body += chunk;
    asked.push({ method: req.method, url: req.url, auth: req.headers.authorization, once: req.headers['idempotency-key'], body: body && JSON.parse(body) });
    const answer = (status: number, data: unknown) => void res.writeHead(status, { 'content-type': 'application/json' }).end(JSON.stringify(data));
    if (down) return answer(500, {});
    if (req.method === 'POST') {
      const id = `cs_${sessions.size + 1}`;
      sessions.set(id, { id, type: 'checkout_session', attributes: { ...JSON.parse(body).data.attributes, checkout_url: `http://pay.test/${id}`, status: 'active', payments: [] } });
      return answer(200, { data: sessions.get(id) });
    }
    const found = sessions.get(req.url!.split('/').at(-1)!);
    return found ? answer(200, { data: found }) : answer(404, { errors: [] });
  });
  await new Promise<void>((done) => bank.listen(0, '127.0.0.1', done));
  const game = new Game(':memory:');
  const payments = options.closed ? null : createPayments({ secretKey: 'sk_test_x', webhookSecret: SECRET, base: address(bank) });
  const app = createApp(game, { payments, homes: ['https://game.example'] });
  await new Promise<void>((done) => app.listen(0, '127.0.0.1', done));
  t.after(() => {
    app.town.close();
    for (const server of [app, bank]) (server.closeAllConnections(), server.close());
  });
  game.register(token, { name: 'Tala', avatar: { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' } });
  const id = game.authenticate(token);
  if (options.linked !== false) game.db.prepare("INSERT INTO identities (provider, subject, player_id, label, created_at) VALUES ('email', 'x@example.com', ?, 'x@example.com', 0)").run(id);
  const call = async (path: string, body?: object, key = token) => {
    const res = await fetch(address(app) + path, { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${key}`, 'content-type': 'application/json' }, body: body && JSON.stringify(body) });
    return { status: res.status, body: (await res.json()) as any };
  };
  const tell = async (session: string, how: { secret?: string; at?: number; type?: string; live?: boolean } = {}) => {
    const body = JSON.stringify({ data: { id: 'evt_1', type: 'event', attributes: { type: how.type ?? 'checkout_session.payment.paid', livemode: false, data: sessions.get(session) ?? { id: session } }, padding: 'x'.repeat(9000) } });
    const at = Math.floor((how.at ?? Date.now()) / 1000);
    const signed = createHmac('sha256', how.secret ?? SECRET).update(`${at}.${body}`).digest('hex');
    return (await fetch(`${address(app)}/payments/paymongo`, { method: 'POST', body, headers: { 'paymongo-signature': how.live ? `t=${at},te=,li=${signed}` : `t=${at},te=${signed},li=` } })).status;
  };
  const payFor = (session: string, pesos: number, status = 'paid') => sessions.get(session).attributes.payments.push({ id: `pay_${session}`, attributes: { amount: pesos * 100, currency: 'PHP', status } });
  return { game, id, call, tell, payFor, asked, fail: (on: boolean) => (down = on), cash: () => game.state(id).cash };
}

test('a top-up gives one LlamaCash for each peso, exactly once', async (t) => {
  const { call, tell, payFor, asked, cash, game, id } = await setup(t);
  const { body } = await call('/v1/cash/topup', { pesos: 100 });
  assert.deepEqual(body, { url: 'http://pay.test/cs_1', pesos: 100 });
  const sent = asked[0];
  assert.equal(sent.auth, `Basic ${Buffer.from('sk_test_x:').toString('base64')}`);
  assert.deepEqual(sent.body.data.attributes.line_items, [{ name: '100 LlamaCash', amount: 10_000, currency: 'PHP', quantity: 1 }]);
  assert.ok(sent.body.data.attributes.payment_method_types.includes('gcash'));
  assert.equal(sent.body.data.attributes.success_url, 'https://game.example/paid');
  assert.equal(sent.once, sent.body.data.attributes.reference_number);
  assert.ok(!JSON.stringify(sent.body).includes('Tala') && !JSON.stringify(sent.body).includes('example.com'));

  // Nothing is given before the money is there, not even for a genuine message.
  assert.equal(await tell('cs_1'), 200);
  assert.equal((await call('/v1/cash/check', {})).body.got, 0);
  payFor('cs_1', 100, 'failed');
  assert.equal((await call('/v1/cash/check', {})).body.got, 0);
  payFor('cs_1', 100);
  const rev = game.state(id).rev;
  assert.deepEqual(await Promise.all([tell('cs_1'), tell('cs_1'), tell('cs_1')]), [200, 200, 200]);
  assert.equal((await call('/v1/cash/check', {})).body.cash, 100);
  assert.equal(cash(), 100);
  assert.ok(game.state(id).rev > rev);
  assert.equal((await call('/v1/ping', {})).body.cash, 100);
  assert.deepEqual((await call('/v1/cash')).body.history.map((h: any) => [h.amount, h.what]), [[100, 'topup']]);
});

test('a player who paid gets it by asking, even without a message', async (t) => {
  const { call, payFor, cash, fail } = await setup(t);
  await call('/v1/cash/topup', { pesos: 50 });
  await call('/v1/cash/topup', { pesos: 200 });
  payFor('cs_1', 50);
  payFor('cs_2', 200);
  fail(true);
  assert.equal((await call('/v1/cash/check', {})).body.error, 'payment_unavailable');
  fail(false);
  assert.equal((await call('/v1/cash/check', {})).body.got, 250);
  assert.equal((await call('/v1/cash/check', {})).body.got, 0);
  assert.equal(cash(), 250);
});

test('false messages and wrong amounts give nothing', async (t) => {
  const { tell, call, payFor, cash } = await setup(t);
  await call('/v1/cash/topup', { pesos: 1000 });
  payFor('cs_1', 20);
  assert.equal(await tell('cs_1', { secret: 'guess' }), 401);
  assert.equal(await tell('cs_1', { at: Date.now() - 3_600_000 }), 401);
  assert.equal(await tell('cs_1', { live: true }), 401); // signed for the other mode
  assert.equal(await tell('cs_1', { type: 'payment.failed' }), 200);
  assert.equal(await tell('cs_unknown'), 200);
  assert.equal(await tell('cs_1'), 200); // 20 pesos came for 1000 LlamaCash: a person must look at it
  assert.equal(cash(), 0);
});

test('only known amounts, only on a saved farm, and only while top-ups are open', async (t) => {
  const { call, game, id } = await setup(t);
  for (const pesos of [0, -50, 51, 1.5, '100', null, 1e9]) assert.equal((await call('/v1/cash/topup', { pesos })).status, 400);
  assert.equal((await call('/v1/cash/topup', { pesos: 50 }, 'b'.repeat(64))).status, 401);
  for (let i = 0; i < 10; i++) await call('/v1/cash/topup', { pesos: 50 });
  assert.equal((await call('/v1/cash/topup', { pesos: 50 })).body.error, 'too_many_tries');
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM topups').get()!.n, 10);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM cash').get()!.n, 0);

  const guest = await setup(t, { linked: false });
  assert.equal((await guest.call('/v1/cash/topup', { pesos: 50 })).body.error, 'save_farm_first');
  const closed = await setup(t, { closed: true });
  assert.equal((await closed.call('/v1/cash')).body.open, false);
  assert.equal((await closed.call('/v1/cash/topup', { pesos: 50 })).body.error, 'topup_closed');
  assert.equal(await closed.tell('cs_1'), 404);
});

test('money that arrives after the farm was erased goes to nobody', async (t) => {
  const { call, tell, payFor, game, id } = await setup(t);
  await call('/v1/cash/topup', { pesos: 100 });
  game.deletePlayer(id);
  payFor('cs_1', 100);
  assert.equal(await tell('cs_1'), 200);
  assert.ok(game.db.prepare('SELECT payment FROM topups').get()!.payment);
});
