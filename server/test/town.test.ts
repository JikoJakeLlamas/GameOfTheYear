import assert from 'node:assert/strict';
import { once } from 'node:events';
import type { AddressInfo } from 'node:net';
import { after, test } from 'node:test';
import { WebSocket } from 'ws';
import { Admin } from '../src/admin.ts';
import { Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';
import { CAPACITY } from '../src/town.ts';
import { oldFarms } from './helpers.ts';

type Message = Record<string, any>;
const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const token = (n: number) => n.toString(16).padStart(64, '0');
const apps: ReturnType<typeof createApp>[] = [];
after(() => apps.forEach((a) => (a.town.close(), a.closeAllConnections(), a.close())));

async function setup() {
  const game = oldFarms(new Game(':memory:'));
  const app = createApp(game, { adminRemote: false });
  apps.push(app);
  app.listen(0, '127.0.0.1');
  await once(app, 'listening');
  const url = `ws://127.0.0.1:${(app.address() as AddressInfo).port}/v1/town`;
  const visit = async (n: number, name = `Player ${n}`) => {
    game.register(token(n), { name, avatar });
    const socket = new WebSocket(url, { headers: { authorization: `Bearer ${token(n)}` } });
    const heard: Message[] = [];
    socket.on('message', (d) => heard.push(JSON.parse(String(d))));
    const next = async (t: string): Promise<Message> => {
      for (let i = 0; i < 700; i++) {
        const at = heard.findIndex((m) => m.t === t);
        if (at >= 0) return heard.splice(at, 1)[0]!;
        await new Promise((r) => setTimeout(r, 10));
      }
      throw new Error(`${name} never heard ${t}`);
    };
    const welcome = await next('welcome');
    return { socket, heard, next, welcome, send: (m: object) => socket.send(JSON.stringify(m)), player: game.authenticate(token(n)) };
  };
  return { game, app, url, visit };
}

test('others in town see new clothes at once', async () => {
  const { visit, url } = await setup();
  const a = await visit(1);
  const b = await visit(2);
  await a.next('join');
  const res = await fetch(`${url.replace(/^ws/, 'http').replace(/\/v1\/town$/, '')}/v1/actions/dress`, {
    method: 'POST', headers: { authorization: `Bearer ${token(2)}`, 'content-type': 'application/json' }, body: JSON.stringify({ requestId: 'new-clothes', avatar: { ...avatar, body: 'woman', outfit: 'jeans' } }),
  });
  assert.equal(res.status, 200);
  assert.equal((await a.next('leave')).id, b.welcome.you);
  const { person } = await a.next('join');
  assert.equal(person.name, 'Player 2');
  assert.equal(person.avatar.outfit, 'jeans');
});

test('players see each other arrive, walk, greet and leave', async () => {
  const { visit, app } = await setup();
  const a = await visit(1);
  const b = await visit(2);
  assert.equal(b.welcome.people[0].name, 'Player 1');
  assert.deepEqual(Object.keys(b.welcome.people[0]).sort(), ['avatar', 'id', 'name', 'pet', 'ride', 'stays', 'title', 'x', 'z']);
  assert.equal((await a.next('join')).person.id, b.welcome.you);
  b.send({ t: 'move', x: 10.123, z: 900 });
  assert.deepEqual((await a.next('moves')).list, [[b.welcome.you, 10.12, 45]]);
  b.send({ t: 'say', what: 'hello' });
  assert.deepEqual(await a.next('say'), { t: 'say', id: b.welcome.you, what: 'hello' });
  assert.equal((await b.next('say')).id, b.welcome.you);
  // Free text, inherited property names and greetings in quick succession go nowhere.
  for (const what of ['call me at 0917', 'constructor', 'bye']) b.send({ t: 'say', what });
  b.send({ t: 'move', x: 'far', z: 1 });
  b.send({ t: 'move', x: 5, z: 5 });
  assert.deepEqual((await a.next('moves')).list, [[b.welcome.you, 5, 5]]);
  assert.equal(a.heard.some((m) => m.t === 'say'), false);
  b.socket.close();
  assert.equal((await a.next('leave')).id, b.welcome.you);
  assert.equal(app.town.size, 1);
});

test('moves reach the others, and sitting lasts until the next step', async () => {
  const { visit } = await setup();
  const a = await visit(1);
  const b = await visit(2);
  await a.next('join');
  for (const what of ['constructor', 'fly', 7]) b.send({ t: 'emote', what });
  b.send({ t: 'emote', what: 'sit' });
  b.send({ t: 'emote', what: 'wave' }); // too soon after the last one
  assert.deepEqual(await a.next('emote'), { t: 'emote', id: b.welcome.you, what: 'sit' });
  const c = await visit(3);
  assert.equal(c.welcome.people.find((p: { id: number }) => p.id === b.welcome.you).stays, 'sit', 'who comes later sees it too');
  assert.equal(b.heard.some((m) => m.t === 'emote'), false);
  b.send({ t: 'move', x: 20, z: 20 });
  await c.next('moves');
  const d = await visit(4);
  assert.equal(d.welcome.people.find((p: { id: number }) => p.id === b.welcome.you).stays, '');
  assert.equal(a.heard.some((m) => m.t === 'emote'), false);
});

test('strangers, broken messages and floods are refused', async () => {
  const { url, visit, app } = await setup();
  const [error] = await once(new WebSocket(url, { headers: { authorization: `Bearer ${token(99)}` } }), 'error');
  assert.match(String(error), /401/);
  const closed = [];
  for (const [n, spoil] of [[1, (s: WebSocket) => s.send('{nope')], [2, (s: WebSocket) => s.send('x'.repeat(600))], [3, (s: WebSocket) => { for (let i = 0; i < 120; i++) s.send('{"t":"move","x":1,"z":1}'); }]] as const) {
    const v = await visit(n);
    closed.push(once(v.socket, 'close'));
    spoil(v.socket);
  }
  await Promise.all(closed);
  assert.equal(app.town.size, 0);
});

test('a second device takes over, and a full town opens another copy', async () => {
  const { visit } = await setup();
  const first = await visit(1);
  const gone = once(first.socket, 'close');
  await visit(1);
  assert.equal((await gone)[0], 4001);
  for (let n = 2; n <= CAPACITY; n++) assert.equal((await visit(n)).welcome.people.length, n - 1);
  assert.equal((await visit(CAPACITY + 1)).welcome.people.length, 0);
});

test('hiding works both ways, and a reported name reaches the admin', async () => {
  const { visit, game } = await setup();
  const a = await visit(1);
  const b = await visit(2, 'Rude Name');
  a.send({ t: 'report', id: b.welcome.you });
  assert.deepEqual(await a.next('welcome'), { t: 'welcome', you: a.welcome.you, hidden: 1, people: [] });
  assert.equal((await b.next('leave')).id, a.welcome.you);
  b.send({ t: 'say', what: 'hello' });
  await b.next('say');
  assert.equal(a.heard.some((m) => m.t === 'say'), false);

  const admin = new Admin(game);
  admin.setPassword('owner@example.com', 'long enough password');
  const id = admin.authenticate(admin.login({ email: 'owner@example.com', password: 'long enough password' }, 'ip'));
  assert.equal(admin.overview({}).reported, 1);
  assert.equal(admin.players(new URLSearchParams({ reported: '1' })).players.length, 1);
  assert.equal(admin.player(b.player).reports[0]!.name, 'Rude Name');
  const renamed = admin.rename(id, b.player);
  assert.equal(renamed.name, `Farmer ${b.player}`);
  assert.equal(renamed.reports.length, 0);
  assert.equal(renamed.history[0]!.reason, 'Rude Name');

  a.send({ t: 'unhide' });
  const again = await a.next('welcome');
  assert.equal(again.hidden, 0);
  assert.equal(again.people.length, 1);
});

test('visitors see the farm but nothing private, and only while the owner allows it', async () => {
  const { visit, game } = await setup();
  const [a, b] = [await visit(1), await visit(2)];
  let n = 0;
  const act = (action: string, params: object) => game.act(b.player, action, { ...params, requestId: `visit-req-${++n}` });
  act('plant', { x: 5, y: 9, crop: 'tomato' });
  act('place_decor', { kind: 'fence', x: 6, y: 9 });
  a.send({ t: 'visit', id: b.welcome.you });
  const { farm } = await a.next('farm');
  assert.deepEqual(Object.keys(farm).sort(), ['animals', 'decor', 'ground', 'hearted', 'house', 'land', 'layout', 'mayHelp', 'name', 'pets', 'plantings', 'ranch', 'room', 'trees', 'trophies']);
  assert.equal(farm.name, 'Player 2');
  assert.equal(farm.plantings.length, 1);
  assert.deepEqual(farm.decor, [{ x: 6, y: 9, kind: 'fence' }]);
  const later = () => new Promise((r) => setTimeout(r, 1100));

  assert.throws(() => act('set_visits', { who: 'constructor' }), { code: 'bad_request' });
  assert.equal(act('set_visits', { who: 'nobody' }).state.visits, 'nobody');
  await later();
  a.send({ t: 'visit', id: b.welcome.you });
  assert.equal((await a.next('farm')).farm, null);
  act('set_visits', { who: 'everyone' });
  b.send({ t: 'hide', id: a.welcome.you });
  await a.next('leave');
  await later();
  a.send({ t: 'visit', id: b.welcome.you });
  assert.equal((await a.next('farm')).farm, null);
});

test('town: a request and a gift reach the other player, and hiding ends the friendship', async () => {
  const { visit, game } = await setup();
  const [a, b] = [await visit(1), await visit(2)];
  a.send({ t: 'friend', id: b.welcome.you });
  assert.equal((await a.next('friend')).status, 'sent');
  assert.equal((await b.next('requests')).count, 1);
  b.send({ t: 'friend', id: a.welcome.you });
  assert.equal((await b.next('friend')).status, 'friends');
  game.addItem(a.player, 'egg', 1);
  const friend = Number(game.db.prepare('SELECT id FROM friends').get()!.id);
  game.act(a.player, 'send_gift', { friend, item: 'egg', qty: 1, note: 'enjoy', requestId: 'town-gift-1' });
  assert.equal((await b.next('gifts')).count, 1);
  a.send({ t: 'hide', id: b.welcome.you });
  await a.next('welcome');
  a.send({ t: 'unhide' });
  const { people } = await a.next('welcome');
  // Friends again would answer 'friends', so the friendship is really gone.
  a.send({ t: 'friend', id: people[0].id });
  assert.equal((await a.next('friend')).status, 'sent');
});

test('suspended and erased players leave the town', async () => {
  const { visit, game, app } = await setup();
  const [a, b, c] = [await visit(1), await visit(2), await visit(3)];
  c.send({ t: 'report', id: a.welcome.you });
  c.send({ t: 'hide', id: b.welcome.you });
  await c.next('welcome');
  await c.next('welcome');
  const closed = [once(a.socket, 'close'), once(b.socket, 'close')];
  game.db.prepare("UPDATE players SET suspended_reason = 'x' WHERE id = ?").run(a.player);
  game.deletePlayer(b.player);
  for (const [code] of await Promise.all(closed)) assert.equal(code, 4003);
  assert.equal(app.town.size, 1);
  game.deletePlayer(a.player);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM reports').get()!.n, 0);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM hidden_players').get()!.n, 0);
});
