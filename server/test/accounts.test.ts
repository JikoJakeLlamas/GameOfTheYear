import assert from 'node:assert/strict';
import { once } from 'node:events';
import { createServer, type IncomingMessage, request, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { after, test } from 'node:test';
import { Accounts } from '../src/accounts.ts';
import { Admin } from '../src/admin.ts';
import { createFacebook } from '../src/facebook.ts';
import { Game, hash } from '../src/game.ts';
import { oldFarms } from './helpers.ts';
import { createApp } from '../src/http.ts';

const PROFILE = { name: 'Tala', avatar: { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' } };
const PHONE = 'a'.repeat(64);
const NEW_PHONE = 'b'.repeat(64);
const OTHER = 'c'.repeat(64);
const EMAIL = 'tala@example.com';
const code = (c: string) => ({ code: c });
const servers: Server[] = [];
after(() => servers.forEach((s) => (s.closeAllConnections(), s.close())));
async function listen(server: Server) {
  servers.push(server.listen(0, '127.0.0.1'));
  await new Promise((r) => server.once('listening', r));
  return `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
}

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const inbox: { email: string; code: string }[] = [];
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const mailer = { live: true, sendCode: async (email: string, c: string) => void inbox.push({ email, code: c }) };
  const accounts = new Accounts(game, mailer, null);
  const login = async (token: string, email = EMAIL, extra = {}) => {
    clock.t += 60_000;
    await accounts.requestEmailCode(token, { email }, 'ip' + clock.t);
    return accounts.verify(token, { code: inbox.at(-1)!.code, ...extra });
  };
  return { clock, inbox, game, mailer, accounts, login };
}

test('a guest saves the farm by email and gets it back on a new phone', async () => {
  const { game, login, accounts } = setup();
  game.register(PHONE, PROFILE);
  const id = game.authenticate(PHONE);
  game.act(id, 'buy', { item: 'tomato_seed', qty: 1, requestId: 'request-1' });
  assert.throws(() => accounts.signOut(PHONE), code('guest_farm'));
  assert.equal((await login(PHONE, ' TALA@Example.com ')).status, 'linked');
  const back = await login(NEW_PHONE);
  assert.equal(back.status, 'signed_in');
  assert.equal(back.state?.coins, 18);
  assert.equal(back.state?.account.email, EMAIL);
  assert.equal(game.authenticate(NEW_PHONE), id);
  accounts.signOut(PHONE);
  assert.throws(() => game.authenticate(PHONE), code('unauthorized'));
  assert.equal(game.authenticate(NEW_PHONE), id);
});

test('signing up by email first links the new farm', async () => {
  const { game, login } = setup();
  assert.equal((await login(PHONE)).status, 'new');
  assert.equal(game.register(PHONE, PROFILE).account.email, EMAIL);
  assert.equal((await login(NEW_PHONE)).status, 'signed_in');
});

test('an account with a farm never silently replaces another farm', async () => {
  const { game, login, accounts, inbox } = setup();
  game.register(PHONE, PROFILE);
  await login(PHONE);
  game.register(OTHER, { ...PROFILE, name: 'Guest' });
  const guest = game.authenticate(OTHER);
  assert.deepEqual(await login(OTHER), { status: 'in_use', name: 'Tala' });
  assert.equal(game.authenticate(OTHER), guest);
  assert.equal(accounts.verify(OTHER, { code: inbox.at(-1)!.code, switch: true }).status, 'signed_in');
  assert.equal(game.authenticate(OTHER), game.authenticate(PHONE));
  await assert.rejects(login(PHONE, 'second@example.com'), code('already_linked'));
});

test('codes: right device only, five tries, ten minutes, resend limits', async () => {
  const { clock, inbox, accounts, mailer } = setup();
  await accounts.requestEmailCode(PHONE, { email: EMAIL }, 'ip');
  const good = inbox[0].code;
  assert.match(good, /^\d{6}$/);
  assert.throws(() => accounts.verify(OTHER, { code: good }), code('code_expired'));
  await assert.rejects(accounts.requestEmailCode(PHONE, { email: EMAIL }, 'ip'), code('code_just_sent'));
  const bad = good === '000000' ? '000001' : '000000';
  for (let i = 0; i < 5; i++) assert.throws(() => accounts.verify(PHONE, { code: bad }), code('wrong_code'));
  assert.throws(() => accounts.verify(PHONE, { code: good }), code('code_expired'));
  clock.t += 60_000;
  await accounts.requestEmailCode(PHONE, { email: EMAIL }, 'ip');
  clock.t += 10 * 60_000;
  assert.throws(() => accounts.verify(PHONE, { code: inbox[1].code }), code('code_expired'));
  for (let i = 0; i < 6; i++) {
    await accounts.requestEmailCode(PHONE, { email: EMAIL }, 'ip');
    clock.t += 60_000;
  }
  await assert.rejects(accounts.requestEmailCode(PHONE, { email: EMAIL }, 'ip'), code('too_many_codes'));
  for (const email of ['x', 'a@b', 'a b@c.de', 'a@b.co,c@d.co', 'a@b.co\nBcc: c@d.co', null])
    await assert.rejects(accounts.requestEmailCode(PHONE, { email }, 'ip2'), code('bad_email'));
  mailer.sendCode = async () => {
    throw new Error('test: mail server is down');
  };
  await assert.rejects(accounts.requestEmailCode(PHONE, { email: 'new@example.com' }, 'ip3'), code('mail_failed'));
});

test('facebook: full login through a fake Facebook, retrieval, and forged returns', async () => {
  const asked: string[] = [];
  const FACE = Buffer.from([0xff, 0xd8, 0xff, 1, 2, 3]);
  let shown: object = {};
  const fake = await listen(
    createServer((req, res) => {
      const url = new URL(req.url!, 'http://x');
      if (url.pathname === '/face.jpg') return void res.writeHead(200).end(FACE);
      asked.push(url.pathname);
      if (url.pathname.endsWith('/access_token')) {
        const ok = url.searchParams.get('client_secret') === 'secret' && url.searchParams.get('code') === 'fb-code';
        return void res.writeHead(ok ? 200 : 400).end(JSON.stringify({ access_token: 'T' }));
      }
      const ok = req.headers.authorization === 'Bearer T';
      res.writeHead(ok ? 200 : 401).end(JSON.stringify({ id: '12345', name: 'Tala <b>Reyes</b>', picture: { data: shown } }));
    }),
  );
  const facebook = createFacebook({ appId: 'app', appSecret: 'secret', publicUrl: 'https://game.example', dialogBase: fake, graphBase: fake });
  const base = await listen(createApp(new Game(':memory:'), { facebook, homes: ['https://game.example', 'https://old.example'] }));
  const post = async (token: string, path: string, body = {}) =>
    (await fetch(base + path, { method: 'POST', headers: { authorization: `Bearer ${token}` }, body: JSON.stringify(body) })).json() as Promise<any>;
  const login = async (token: string) => {
    const { url } = await post(token, '/v1/auth/facebook');
    const dialog = new URL(url);
    assert.equal(dialog.pathname, '/v27.0/dialog/oauth');
    assert.equal(dialog.searchParams.get('redirect_uri'), 'https://game.example/auth/facebook/callback');
    const back = `${base}/auth/facebook/callback?code=fb-code&state=${dialog.searchParams.get('state')}`;
    const page = await (await fetch(back)).text();
    assert.equal((await fetch(back)).status, 400, 'a return address works once');
    return post(token, '/v1/auth/verify', { code: /<b>(\d{6})<\/b>/.exec(page)![1] });
  };
  const picture = async (token: string) => (await (await fetch(base + '/v1/picture', { headers: { authorization: `Bearer ${token}` } })).json()) as any;
  await post(PHONE, '/v1/register', PROFILE);
  shown = { url: 'https://evil.example/face.jpg' };
  const linked = await login(PHONE);
  assert.equal(linked.status, 'linked');
  assert.equal(linked.state.face, null, 'a picture from anywhere else is not fetched');
  assert.equal((await picture(PHONE)).picture, null);
  shown = { url: `${fake}/face.jpg` };
  const again = await login(NEW_PHONE);
  assert.equal(again.status, 'signed_in');
  assert.ok(again.state.face > 0);
  assert.equal((await picture(PHONE)).picture, FACE.toString('base64'), 'the player sees their Facebook picture');
  assert.equal((await picture('f'.repeat(64))).error, 'unauthorized', 'and nobody else');
  assert.equal(again.state.account.facebook, 'Tala <b>Reyes</b>');
  assert.equal((await fetch(`${base}/auth/facebook/callback?code=fb-code&state=forged`)).status, 400);
  assert.ok(asked.every((p) => p.startsWith('/v27.0/')));

  // On the website the player comes straight back into the game.
  const start = async (token: string) => new URL((await post(token, '/v1/auth/facebook', { web: true })).url).searchParams.get('state');
  const back = async (query: string) => (await fetch(`${base}/auth/facebook/callback?${query}`, { redirect: 'manual' })).headers.get('location');
  const landed = await back('code=fb-code&state=' + (await start(OTHER)));
  assert.match(landed!, /^\/#login=\d{6}$/);
  assert.equal((await post('d'.repeat(64), '/v1/auth/verify', { code: landed!.slice(-6) })).error, 'code_expired', 'only for the browser that asked');
  assert.equal((await post(OTHER, '/v1/auth/verify', { code: landed!.slice(-6) })).status, 'signed_in');
  // With two addresses, players return to the one they began on, and never to a stranger's.
  const from = async (host: string) => {
    const req = request(base + '/v1/auth/facebook', { method: 'POST', headers: { host, authorization: `Bearer ${OTHER}` } });
    req.end('{"web":true}');
    const [res] = (await once(req, 'response')) as [IncomingMessage];
    const { url } = JSON.parse(Buffer.concat(await res.toArray()).toString()) as { url: string };
    return back('code=fb-code&state=' + new URL(url).searchParams.get('state'));
  };
  assert.match((await from('old.example'))!, /^https:\/\/old\.example\/#login=\d{6}$/);
  assert.match((await from('evil.example'))!, /^\/#login=\d{6}$/);
  assert.equal(await back('error=access_denied&state=' + (await start(OTHER))), '/#login=failed');
  for (const path of ['/privacy', '/terms', '/delete-data']) assert.match(await (await fetch(base + path)).text(), /Llama Town/);
});

test('logins from before accounts existed keep working, and stay signed out after a restart', () => {
  const dir = mkdtempSync(join(tmpdir(), 'llama-'));
  const file = join(dir, 't.db');
  try {
    let game = new Game(file, () => 1000);
    game.register(PHONE, PROFILE);
    game.close();
    // Rebuild how version 0 stored a login.
    const db = new DatabaseSync(file);
    db.prepare('UPDATE players SET token_hash = ?').run(hash(PHONE));
    db.exec('DROP TABLE sessions; DROP TABLE buildings; ALTER TABLE furniture DROP COLUMN storey; ALTER TABLE players DROP COLUMN suspended_reason; ALTER TABLE players DROP COLUMN visits_open; ALTER TABLE players DROP COLUMN energy; ALTER TABLE players DROP COLUMN energy_at; ALTER TABLE players DROP COLUMN land; ALTER TABLE players DROP COLUMN wardrobe; ALTER TABLE plantings DROP COLUMN fertilized; ALTER TABLE plantings DROP COLUMN watered; ALTER TABLE plantings DROP COLUMN pest; ALTER TABLE plantings DROP COLUMN pest_at; ALTER TABLE animals DROP COLUMN fur; ALTER TABLE animals DROP COLUMN rest_until; ' + ['points', 'settled', 'soil_more'].map((c) => `ALTER TABLE players DROP COLUMN ${c};`).join('') + ' PRAGMA user_version = 0');
    db.close();
    game = new Game(file, () => 2000);
    game.authenticate(PHONE);
    assert.equal(game.state(1).visits, 'everyone');
    assert.equal(game.state(1).energy.amount, 100);
    assert.equal(game.state(1).land, 1);
    assert.deepEqual(game.state(1).wardrobe, []);
    game.db.exec('DELETE FROM sessions');
    game.close();
    game = new Game(file, () => 3000);
    assert.throws(() => game.authenticate(PHONE), code('unauthorized'));
    game.close();
  } finally {
    rmSync(dir, { recursive: true });
  }
});

test('admin: active players, search and details', async () => {
  const { clock, game, login } = setup();
  const admin = new Admin(game);
  game.register(PHONE, PROFILE);
  await login(PHONE);
  clock.t += 2 * 86_400_000;
  game.register(OTHER, { ...PROFILE, name: 'Guest_1' });
  assert.deepEqual(admin.overview({}), { services: {}, activeNow: 1, activeDay: 1, activeWeek: 2, newDay: 1, reported: 0, total: 2, guests: 1 });
  const find = (q: string) => admin.players(new URLSearchParams(q)).players.map((p: any) => p.name);
  assert.deepEqual(find(''), ['Guest_1', 'Tala']);
  assert.deepEqual(find('search=TALA@'), ['Tala']);
  assert.deepEqual(find('search=%25'), []);
  assert.deepEqual(find('active=1'), ['Guest_1']);
  clock.t += 150_000;
  assert.deepEqual(find('active=1'), []);
  game.authenticate(PHONE);
  assert.deepEqual(find('active=1'), ['Tala']);
  const tala = admin.player(1);
  assert.equal(tala.account.email, EMAIL);
  assert.equal(tala.animals[0].kind, 'Llama');
  assert.equal(JSON.stringify(tala).includes(hash(PHONE)), false);
  assert.throws(() => admin.player(99), code('not_found'));
});

test('a player can erase the account, and nothing personal stays behind', async () => {
  const { game, login, accounts } = setup();
  const admin = new Admin(game);
  game.register(PHONE, PROFILE);
  await login(PHONE);
  await login(NEW_PHONE);
  game.act(game.authenticate(PHONE), 'plant', { x: 9, y: 9, crop: 'tomato', requestId: 'request-1' });
  game.register(OTHER, { ...PROFILE, name: 'Neighbor' });
  assert.throws(() => accounts.deleteAccount(PHONE, { confirm: 'yes' }), code('not_confirmed'));
  accounts.deleteAccount(PHONE, { confirm: 'DELETE' });
  for (const token of [PHONE, NEW_PHONE]) assert.throws(() => game.authenticate(token), code('unauthorized'));
  assert.deepEqual(admin.players(new URLSearchParams()).players.map((p: any) => p.name), ['Neighbor']);
  const tables = game.db.prepare("SELECT name FROM sqlite_master WHERE type = 'table'").all();
  for (const { name } of tables) {
    const dump = JSON.stringify(game.db.prepare(`SELECT * FROM "${name}"`).all());
    assert.equal(dump.includes(EMAIL) || dump.includes('Tala'), false, `${name} still has personal data`);
  }
  assert.equal(game.state(game.authenticate(OTHER)).animals.length, 1);
  assert.equal((await login(NEW_PHONE)).status, 'new');
});

test('suspending blocks play and sign-in everywhere, and restoring brings the farm back', async () => {
  const { game, login, accounts } = setup();
  const admin = new Admin(game);
  admin.setPassword('boss@example.com', 'correct horse');
  const boss = admin.authenticate(admin.login({ email: 'boss@example.com', password: 'correct horse' }, 'ip'));
  game.register(PHONE, PROFILE);
  await login(PHONE);
  const id = game.authenticate(PHONE);
  assert.throws(() => admin.suspend(boss, id, { reason: ' ' }), code('bad_reason'));
  assert.throws(() => admin.suspend(boss, 99, { reason: 'Cheating' }), code('not_found'));
  assert.throws(() => admin.paid(boss, id, { what: 'license', on: true, reason: '' }), code('bad_reason'));
  assert.throws(() => admin.paid(boss, 99, { what: 'license', on: true, reason: 'GCash 123' }), code('not_found'));
  assert.throws(() => admin.paid(boss, id, { what: 'license', on: 1, reason: 'GCash 123' }), code('bad_request'));
  assert.equal(admin.paid(boss, id, { what: 'license', on: true, reason: 'GCash 123' }).paid.license, 1);
  assert.equal(admin.paid(boss, id, { what: 'license', on: false, reason: 'Paid back' }).paid.license, 0);
  assert.equal(admin.cash(boss, id, { amount: 100, reason: 'GCash 123' }).cash, 100);
  assert.equal(admin.cash(boss, id, { amount: -150, reason: 'Refunded' }).cash, -50);
  for (const amount of [0, 1.5, '5', null]) assert.throws(() => admin.cash(boss, id, { amount, reason: 'GCash 123' }), code('bad_request'));
  assert.throws(() => admin.cash(boss, id, { amount: 5, reason: '' }), code('bad_reason'));
  assert.throws(() => admin.paid(boss, id, { what: 'dog', on: false, reason: 'Paid back' }), code('nothing_here'));
  assert.throws(() => admin.paid(boss, id, { what: 'horse', on: true, reason: 'GCash 123' }), code('bad_request'));
  assert.equal(admin.paid(boss, id, { what: 'dog', on: true, reason: 'GCash 124' }).paid.dog, 1);
  game.db.exec('DELETE FROM admin_log');
  assert.equal(admin.suspend(boss, id, { reason: 'Cheating' }).suspended, 'Cheating');
  assert.throws(() => game.authenticate(PHONE), { code: 'suspended', reason: 'Cheating' });
  await assert.rejects(login(NEW_PHONE), code('suspended'));
  assert.throws(() => game.authenticate(NEW_PHONE), code('unauthorized'));
  const restored = admin.restore(boss, id);
  assert.deepEqual(restored.history.map((h) => h.action), ['restore', 'suspend']);
  assert.equal(game.authenticate(PHONE), id);
  admin.suspend(boss, id, { reason: 'Again' });
  accounts.deleteAccount(PHONE, { confirm: 'DELETE' });
});

test('admin: login, lockout, and no access for players or other sites', async () => {
  const game = new Game(':memory:');
  const app = createApp(game);
  const base = `${await listen(app)}/admin`;
  const admin = new Admin(game);
  assert.throws(() => admin.setPassword('boss@example.com', 'short'), code('short_password'));
  admin.setPassword('Boss@Example.com', 'correct horse');
  const json = { 'content-type': 'application/json' };
  const login = (password: string, headers: Record<string, string> = json) =>
    fetch(`${base}/api/login`, { method: 'POST', headers, body: JSON.stringify({ email: 'boss@example.com', password }) });

  const page = await fetch(base);
  assert.equal(page.status, 200);
  assert.match(page.headers.get('content-security-policy')!, /frame-ancestors 'none'/);
  assert.equal((await fetch(base, { headers: { 'x-forwarded-for': '1.2.3.4' } })).status, 404);
  game.register(PHONE, PROFILE);
  assert.equal((await fetch(`${base}/api/players`, { headers: { authorization: `Bearer ${PHONE}`, cookie: `admin=${PHONE}` } })).status, 401);
  assert.equal((await login('correct horse', { 'content-type': 'text/plain' })).status, 415);

  const ok = await login('correct horse');
  const cookie = ok.headers.get('set-cookie')!;
  assert.match(cookie, /HttpOnly; SameSite=Strict/);
  const headers = { cookie: cookie.split(';')[0], ...json };
  assert.equal((await fetch(`${base}/api/players`, { headers })).status, 200);
  const suspend = (h: Record<string, string>) => fetch(`${base}/api/players/1/suspend`, { method: 'POST', headers: h, body: '{"reason":"Cheating"}' });
  assert.equal((await suspend(json)).status, 401);
  assert.equal((await suspend(headers)).status, 200);
  await fetch(`${base}/api/logout`, { method: 'POST', headers, body: '{}' });
  assert.equal((await fetch(`${base}/api/players`, { headers })).status, 401);
  for (let i = 0; i < 5; i++) assert.equal((await login('wrong')).status, 401);
  assert.equal((await login('correct horse')).status, 429);
});
