import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { Friends, MAX_FRIENDS } from '../src/friends.ts';
import { Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const DAY = 86_400_000;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const friends = new Friends(game);
  const join = (n: number, name = `Player ${n}`) => {
    const token = n.toString(16).padStart(64, '0');
    game.register(token, { name, avatar });
    return game.authenticate(token);
  };
  const list = (id: number) => friends.list(id, () => false);
  return { clock, game, friends, join, list };
}

test('friends by code: both must agree, and either can end it', () => {
  const { friends, join, list, clock, game } = setup();
  const [a, b, c] = [join(1), join(2), join(3)];
  const typed = list(b).code.toLowerCase().replace(/(.{4})/, '$1 - ');
  assert.equal(list(b).code, list(b).code);
  assert.equal(friends.addByCode(a, { code: typed }).status, 'sent');
  assert.equal(friends.addByCode(a, { code: typed }).status, 'sent');
  assert.deepEqual([friends.waiting(a), friends.waiting(b)], [0, 1]);
  assert.deepEqual(list(a).friends, []);
  assert.deepEqual(list(a).requests, []);
  const [request] = list(b).requests;
  assert.deepEqual(Object.keys(request!), ['id', 'name']);
  // Nobody can answer for someone else, not even the one who asked.
  for (const id of [a, c]) assert.throws(() => friends.accept(id, { id: request!.id }), code('request_gone'));
  assert.throws(() => friends.farm(a, { id: request!.id }), code('not_friends'));
  friends.accept(b, { id: request!.id });
  friends.accept(b, { id: request!.id });
  assert.equal(list(a).friends[0]!.name, 'Player 2');
  assert.equal(list(a).friends[0]!.status, 'online');
  clock.t += 200_000;
  assert.equal(list(a).friends[0]!.status, 'offline');

  const act = (who: string) => game.act(b, 'set_visits', { who, requestId: `friend-req-${who}` });
  act('friends');
  assert.equal(friends.farm(a, { id: request!.id }).farm!.name, 'Player 2');
  assert.equal(game.publicFarm(b, false), null);
  act('nobody');
  assert.equal(friends.farm(a, { id: request!.id }).farm, null);
  friends.remove(c, { id: request!.id });
  assert.equal(list(a).friends.length, 1);
  friends.remove(a, { id: request!.id });
  assert.deepEqual([list(a).friends, list(b).friends], [[], []]);
  assert.throws(() => friends.addByCode(a, { code: 'nope' }), code('no_such_code'));
  assert.throws(() => friends.addByCode(a, { code: list(a).code }), code('own_code'));
});

test('a no stays quiet for a week, and asking each other makes friends', () => {
  const { friends, join, list, clock } = setup();
  const [a, b] = [join(1), join(2)];
  friends.ask(a, b);
  friends.remove(b, { id: list(b).requests[0]!.id });
  assert.deepEqual(friends.ask(a, b), { status: 'sent' });
  assert.equal(friends.waiting(b), 0);
  clock.t += 7 * DAY;
  assert.deepEqual(friends.ask(a, b), { status: 'sent', asked: b });
  friends.remove(b, { id: list(b).requests[0]!.id });
  // The one who said no can change their mind right away.
  assert.deepEqual(friends.ask(b, a), { status: 'sent', asked: a });
  assert.deepEqual(friends.ask(a, b), { status: 'friends' });
});

test('hidden players cannot ask, lists have a limit, and erasing leaves nothing', () => {
  const { friends, join, list, clock, game } = setup();
  const [a, b] = [join(1), join(2)];
  game.db.prepare('INSERT INTO hidden_players VALUES (?, ?)').run(b, a);
  assert.deepEqual(friends.ask(a, b), { status: 'sent' });
  assert.equal(friends.waiting(b), 0);
  for (let n = 0; n < MAX_FRIENDS; n++) {
    clock.t += 3_600_000;
    const other = join(100 + n);
    friends.ask(other, a);
    friends.accept(a, { id: list(a).requests[0]!.id });
  }
  clock.t += 3_600_000;
  const late = join(999);
  friends.ask(late, a);
  assert.throws(() => friends.accept(a, { id: list(a).requests[0]!.id }), code('too_many_friends'));
  assert.throws(() => friends.ask(a, join(1000)), code('too_many_friends'));
  game.deletePlayer(a);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM friends').get()!.n, 0);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM friend_codes WHERE player_id = ?').get(a)!.n, 0);
  for (let n = 0; n < 20; n++) assert.throws(() => friends.addByCode(b, { code: 'WRONG' }), code('no_such_code'));
  assert.throws(() => friends.addByCode(b, { code: 'WRONG' }), code('too_many_requests'));
});

test('http: friends need a login, and answers never contain player ids', async () => {
  const game = oldFarms(new Game(':memory:'));
  const app = createApp(game).listen(0, '127.0.0.1');
  await new Promise((r) => app.once('listening', r));
  const base = `http://127.0.0.1:${(app.address() as AddressInfo).port}/v1`;
  const call = async (n: number, path: string, body?: object) => {
    const res = await fetch(base + path, { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${n.toString(16).padStart(64, '0')}` }, ...(body ? { body: JSON.stringify(body) } : {}) });
    return { status: res.status, data: (await res.json()) as Record<string, any> };
  };
  try {
    assert.equal((await call(1, '/friends')).status, 401);
    for (const n of [1, 2]) await call(n, '/register', { name: `Player ${n}`, avatar });
    const mine = await call(1, '/friends');
    assert.equal((await call(2, '/friends/add', { code: mine.data.code })).data.status, 'sent');
    assert.equal((await call(1, '/ping', {})).data.friendRequests, 1);
    const { id } = (await call(1, '/friends')).data.requests[0];
    const accepted = await call(1, '/friends/accept', { id });
    assert.deepEqual(accepted.data.friends, [{ id, name: 'Player 2', status: 'online', helps: true }]);
    assert.deepEqual(Object.keys((await call(2, '/friends/farm', { id })).data.farm).sort(), ['animals', 'decor', 'ground', 'hearted', 'house', 'land', 'layout', 'mayHelp', 'name', 'pets', 'plantings', 'ranch', 'room', 'trees', 'trophies']);
    assert.equal((await call(2, '/friends/farm', { id: 'x' })).status, 400);
  } finally {
    app.town.close();
    app.closeAllConnections();
    app.close();
  }
});
