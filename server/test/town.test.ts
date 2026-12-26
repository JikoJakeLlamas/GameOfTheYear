import assert from 'node:assert/strict';
import { once } from 'node:events';
import type { AddressInfo } from 'node:net';
import { after, test } from 'node:test';
import { WebSocket } from 'ws';
import { Admin } from '../src/admin.ts';
import { catalog, Game } from '../src/game.ts';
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
  const visit = async (n: number, name = `Player ${n}`, at = '') => {
    game.register(token(n), { name, avatar });
    const socket = new WebSocket(url + at, { headers: { authorization: `Bearer ${token(n)}` } });
    const heard: Message[] = [];
    let refused: Error | undefined;
    socket.on('error', (e) => (refused = e));
    socket.on('message', (d) => heard.push(JSON.parse(String(d))));
    const next = async (t: string): Promise<Message> => {
      for (let i = 0; i < 700; i++) {
        const at = heard.findIndex((m) => m.t === t);
        if (at >= 0) return heard.splice(at, 1)[0]!;
        if (refused) throw refused;
        await new Promise((r) => setTimeout(r, 10));
      }
      throw new Error(`${name} never heard ${t}`);
    };
    const welcome = await next('welcome');
    return { socket, heard, next, welcome, send: (m: object) => socket.send(JSON.stringify(m)), player: game.authenticate(token(n)) };
  };
  const call = async (n: number, path: string, body?: object): Promise<any> => {
    const res = await fetch(`${url.replace(/^ws/, 'http').replace(/town$/, '')}${path}`, { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${token(n)}` }, ...(body ? { body: JSON.stringify(body) } : {}) });
    return res.json();
  };
  return { game, app, url, visit, call };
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

test('friends see each other on a farm while both are outside, and what changes there', async () => {
  const { game, visit, call, app } = await setup();
  const [a, b] = [await visit(1, 'Owner', '?at=home'), await visit(2)];
  assert.deepEqual(a.welcome.people, []);
  game.db.prepare('UPDATE players SET coins = 900').run();
  await call(2, 'friends/add', { code: (await call(1, 'friends')).code });
  const { requests } = await call(1, 'friends');
  await call(1, 'friends/accept', { id: requests[0].id });
  const friend = requests[0].id;

  // The owner is in the house, so the friend is alone until they come out.
  assert.equal((await call(2, 'friends/farm', { id: friend })).farm.name, 'Owner');
  b.socket.close();
  const guest = await visit(2, 'Player 2', '?at=visit');
  assert.deepEqual(guest.welcome.people, []);
  a.send({ t: 'out', on: true, x: 12, z: 14 });
  const { person } = await guest.next('join');
  assert.deepEqual([person.name, person.home, person.x, person.z], ['Owner', true, 12, 14]);
  assert.equal((await a.next('welcome')).people.length === 0, false);
  guest.send({ t: 'move', x: 13, z: 15 });
  assert.deepEqual((await a.next('moves')).list[0].slice(1), [13, 15]);
  guest.send({ t: 'say', what: 'hello' });
  assert.equal((await a.next('say')).what, 'hello');
  a.send({ t: 'work', what: 'sow' });
  assert.deepEqual(await guest.next('emote'), { t: 'emote', id: person.id, what: 'sow' });

  // Work of the owner shows on the friend's screen, and nobody in town sees either of them.
  const kinds = game.db.prepare('SELECT count(*) AS n FROM decor').get()!.n;
  game.act(a.player, 'place_decor', { kind: 'fence', x: 12, y: 16, requestId: 'fence-for-friends' });
  assert.equal((await guest.next('farm_now')).farm.decor.length, Number(kinds) + 1);
  const c = await visit(3);
  assert.deepEqual(c.welcome.people, []);
  assert.equal(app.town.size, 1);

  // Going inside hides the owner again, and closing the farm sends the friend away.
  a.send({ t: 'out', on: false });
  assert.equal((await guest.next('leave')).id, person.id);
  game.act(a.player, 'set_visits', { who: 'nobody', requestId: 'closed-for-now' });
  assert.equal((await guest.next('farm_now')).farm, null);
  await assert.rejects(visit(2, 'Player 2', '?at=visit'));
});

test('an invitation reaches a friend who plays, and only a friend', async () => {
  const { visit, call, game } = await setup();
  const [a, b] = [await visit(1, 'Owner', '?at=home'), await visit(2)];
  await call(2, 'friends/add', { code: (await call(1, 'friends')).code });
  const { requests: [{ id }] } = await call(1, 'friends');
  a.send({ t: 'invite', friend: id });
  assert.equal((await a.next('invite')).status, 'not_friends');
  await call(1, 'friends/accept', { id });
  game.act(a.player, 'set_visits', { who: 'nobody', requestId: 'closed-for-now' });
  a.send({ t: 'invite', friend: id });
  assert.equal((await a.next('invite')).status, 'closed');
  game.act(a.player, 'set_visits', { who: 'friends', requestId: 'open-for-friends' });
  a.send({ t: 'invite', friend: id });
  assert.deepEqual(await a.next('invite'), { t: 'invite', status: 'sent', name: 'Player 2' });
  assert.deepEqual(await b.next('invited'), { t: 'invited', name: 'Owner', friend: id });
  a.send({ t: 'invite', friend: id });
  assert.equal((await a.next('invite')).status, 'wait');
  b.socket.close();
});

test('games on a farm need two players, and pay a few times a day', async () => {
  const { visit, game, call } = await setup();
  const a = await visit(1, 'Owner', '?at=home');
  a.send({ t: 'out', on: true, x: 12, z: 14 });
  await a.next('welcome');
  a.send({ t: 'game', kind: 'eggs' });
  assert.equal((await a.next('party_no')).why, 'alone');
  game.register(token(2), { name: 'Player 2', avatar });
  await call(2, 'friends/add', { code: (await call(1, 'friends')).code });
  const { requests: [{ id }] } = await call(1, 'friends');
  await call(1, 'friends/accept', { id });
  await call(2, 'friends/farm', { id });
  const b = await visit(2, 'Player 2', '?at=visit');
  const coins = (player: number) => Number(game.db.prepare('SELECT coins FROM players WHERE id = ?').get(player)!.coins);
  const start = [coins(a.player), coins(b.player)];
  const things = catalog.party.games.eggs!.things;
  for (const paid of [true, false]) {
    if (!paid) game.db.prepare('UPDATE party_days SET games = ?').run(catalog.party.paidPerDay);
    a.send({ t: 'game', kind: 'constructor' });
    assert.equal((await a.next('party_no')).why, 'no_room');
    a.send({ t: 'game', kind: 'eggs' });
    const party = await b.next('party');
    assert.deepEqual([party.kind, party.things.length, party.by], ['eggs', things, 'Owner']);
    b.send({ t: 'game', kind: 'chicks' });
    assert.equal((await b.next('party_no')).why, 'playing');
    if (paid) {
      a.send({ t: 'move', x: 90, z: 90 });
      a.send({ t: 'catch', n: party.things[0][0] }); // much too far
    }
    for (const [i, [n, x, z]] of party.things.entries()) {
      const who = i === 0 ? b : a;
      who.send({ t: 'move', x, z });
      who.send({ t: 'catch', n });
      if (i === 1) who.send({ t: 'catch', n }); // twice counts once
      await new Promise((r) => setTimeout(r, 60)); // more at once counts as a flood
      assert.equal((await b.next('caught')).name, i === 0 ? 'Player 2' : 'Owner');
    }
    const [mine, theirs] = [await a.next('party_over'), await b.next('party_over')];
    assert.equal(mine.all, true);
    assert.deepEqual(mine.scores, [{ name: 'Owner', count: things - 1 }, { name: 'Player 2', count: 1 }]);
    assert.deepEqual([mine.coins, theirs.coins], paid ? [15, 10] : [0, 0]);
    a.send({ t: 'game', kind: 'eggs' });
    assert.equal((await a.next('party_no')).why, 'wait');
    a.heard.length = b.heard.length = 0;
    if (paid) await new Promise((r) => setTimeout(r, 3100));
  }
  assert.deepEqual([coins(a.player) - start[0]!, coins(b.player) - start[1]!], [15, 10]);
  game.deletePlayer(b.player);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM party_days').get()!.n, 1);
});
