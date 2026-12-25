import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { Friends } from '../src/friends.ts';
import { catalog, Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const DAY = 86_400_000;
const tokenOf = (n: number) => n.toString(16).padStart(64, '0');

function setup(start = Date.UTC(2026, 11, 23, 4)) {
  const clock = { t: start }; // a Wednesday
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const friends = new Friends(game);
  let made = 0;
  let n = 0;
  const join = () => {
    game.register(tokenOf(++made), { name: `Player ${made}`, avatar });
    return game.authenticate(tokenOf(made));
  };
  const graduate = (id: number) => {
    for (const q of catalog.quests.guide) game.db.prepare('INSERT OR REPLACE INTO quest_progress VALUES (?, 0, ?, ?, 1)').run(id, q.id, q.qty);
  };
  const act = (id: number, action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `rank-test-${++n}` });
  /** Harvests a tomato field at once. */
  const harvest = (id: number, x = 5, requestId?: string) => {
    game.db.prepare("INSERT OR REPLACE INTO plantings (player_id, x, y, crop, planted_at, ready_at) VALUES (?, ?, 10, 'tomato', 0, 1)").run(id, x);
    return act(id, 'harvest', { x, y: 10, ...(requestId ? { requestId } : {}) });
  };
  const heart = (giver: number, owner: number) => {
    game.ranks.visit(giver, owner, false);
    return act(giver, 'give_heart');
  };
  const board = (id: number, query = '') => game.ranks.view(id, friends, new URLSearchParams(query));
  return { clock, game, friends, join, graduate, act, harvest, heart, board };
}

test('farming counts what is grown and made, not what is bought or given', () => {
  const { game, join, act, harvest, board } = setup();
  const [a, b] = [join(), join()];
  const worth = catalog.crops.tomato!.yield * catalog.items.tomato!.sellPrice!;
  harvest(a);
  game.db.prepare('UPDATE players SET coins = 100').run();
  act(b, 'buy', { item: 'tomato_seed', qty: 5 });
  act(a, 'sell', { item: 'tomato', qty: 1 });
  assert.deepEqual(board(b).rows.map(({ key, ...r }) => ({ ...r, key: Boolean(key) })), [{ place: 1, name: 'Player 1', points: worth, me: false, key: true }]);
  game.db.prepare("INSERT INTO crafts (player_id, item, qty, ready_at) VALUES (?, 'cheese', 2, 1)").run(b);
  act(b, 'take_crafts');
  assert.deepEqual(board(b).rows.map((r) => [r.place, r.name, r.points, r.me]), [[1, 'Player 2', 2 * catalog.items.cheese!.sellPrice!, true], [2, 'Player 1', worth, false]]);
});

test('hearts: after the first lessons, once a week for each farm, a few a day, never your own', () => {
  const { clock, game, join, graduate, act, heart, board } = setup();
  const a = join();
  const owners = Array.from({ length: catalog.heartsPerDay + 1 }, join);
  assert.throws(() => act(a, 'give_heart'), code('visit_again'));
  assert.throws(() => heart(a, owners[0]!), code('finish_guide_first'));
  graduate(a);
  assert.throws(() => heart(a, a), code('visit_again'));
  assert.equal(game.ranks.visit(a, owners[0]!, false)!.hearted, false);
  heart(a, owners[0]!);
  assert.equal(game.ranks.visit(a, owners[0]!, false)!.hearted, true);
  assert.throws(() => heart(a, owners[0]!), code('heart_given'));
  for (const o of owners.slice(1, -1)) heart(a, o);
  assert.throws(() => heart(a, owners.at(-1)!), code('no_hearts_left'));
  clock.t += DAY;
  heart(a, owners.at(-1)!);
  assert.throws(() => heart(a, owners[0]!), code('heart_given'));
  // On a tie, the first to get there is ahead.
  assert.deepEqual(board(a, 'board=pretty').rows.map((r) => r.name), owners.map((_, i) => `Player ${i + 2}`));
  act(owners[0]!, 'set_visits', { who: 'nobody' });
  assert.equal(game.ranks.visit(a, owners[0]!, false), null);
  assert.equal(board(a, 'board=pretty').rows[0]!.key, null);
});

test('a new week starts on Monday in the Philippines and brings trophies once', () => {
  const { clock, game, join, graduate, act, harvest, heart, board } = setup();
  const ids = Array.from({ length: 4 }, join);
  ids.forEach((id, i) => { for (let k = 0; k <= i; k++) harvest(id, 5 + k); });
  graduate(ids[0]!);
  heart(ids[0]!, ids[1]!);
  const { endsAt } = board(ids[0]!);
  assert.equal(new Date(endsAt).toISOString(), '2026-12-27T16:00:00.000Z');
  clock.t = endsAt - 1;
  game.ranks.settle();
  assert.deepEqual(game.state(ids[3]!).trophies, []);
  clock.t = endsAt;
  const rev = game.state(ids[3]!).rev;
  for (let i = 0; i < 2; i++) game.authenticate(tokenOf(1));
  const gold = [{ board: 'farming', place: 1, isNew: true }];
  assert.deepEqual(game.state(ids[3]!).trophies, gold);
  assert.ok(game.state(ids[3]!).rev > rev);
  assert.deepEqual(game.state(ids[1]!).trophies.map((t) => [t.board, t.place]), [['pretty', 1], ['farming', 3]]);
  assert.deepEqual(game.state(ids[0]!).trophies, [], 'fourth place gets none');
  assert.deepEqual(board(ids[0]!).rows, []);
  act(ids[3]!, 'see_trophies');
  assert.equal(game.state(ids[3]!).trophies[0]!.isNew, false);
  assert.deepEqual(game.publicFarm(ids[3]!, false)!.trophies, [{ board: 'farming', place: 1 }]);
  assert.equal(board(ids[0]!).endsAt, endsAt + 7 * DAY);
});

test('friends only, hidden, suspended and erased players', () => {
  const { game, friends, join, graduate, harvest, heart, board } = setup();
  const [a, b, c, d] = [join(), join(), join(), join()];
  for (const id of [a, b, c, d]) harvest(id);
  friends.ask(a, b);
  friends.ask(b, a);
  const names = (query = '') => board(a, query).rows.map((r) => r.name);
  assert.deepEqual(names('who=friends'), ['Player 1', 'Player 2']);
  assert.equal(names().length, 4);
  const key = board(a).rows.find((r) => r.name === 'Player 3')!.key;
  assert.equal(game.ranks.visitRow(a, friends, { key }).farm!.name, 'Player 3');
  game.db.prepare('INSERT INTO hidden_players VALUES (?, ?)').run(c, a);
  assert.deepEqual(names(), ['Player 1', 'Player 2', 'Player 4']);
  assert.equal(game.ranks.visitRow(a, friends, { key }).farm, null);
  assert.equal(game.ranks.visitRow(a, friends, { key: 'x' }).farm, null);
  game.db.prepare("UPDATE players SET suspended_reason = 'x' WHERE id = ?").run(d);
  assert.deepEqual(names(), ['Player 1', 'Player 2']);
  graduate(a);
  heart(a, b);
  game.deletePlayer(b);
  game.deletePlayer(a);
  assert.equal(game.db.prepare('SELECT (SELECT count(*) FROM hearts) + (SELECT count(*) FROM trophies) AS n').get()!.n, 0);
});

test('a long board shows the first twenty and the player', () => {
  const { join, harvest, board } = setup();
  const ids = Array.from({ length: 25 }, join);
  for (const id of ids) harvest(id);
  const { rows } = board(ids[24]!);
  assert.equal(rows.length, 21);
  assert.deepEqual([rows[20]!.place, rows[20]!.me], [25, true]);
  assert.equal(board(ids[0]!).rows.length, 20);
});

test('http: ranks need a login and never show player ids', async () => {
  const game = oldFarms(new Game(':memory:'));
  const app = createApp(game).listen(0, '127.0.0.1');
  await new Promise((r) => app.once('listening', r));
  const base = `http://127.0.0.1:${(app.address() as AddressInfo).port}/v1`;
  const call = async (n: number, path: string, body?: object) => {
    const res = await fetch(base + path, { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${tokenOf(n)}` }, ...(body ? { body: JSON.stringify(body) } : {}) });
    return { status: res.status, data: (await res.json()) as Record<string, any> };
  };
  try {
    assert.equal((await call(1, '/ranks')).status, 401);
    for (const n of [1, 2]) await call(n, '/register', { name: `Player ${n}`, avatar });
    game.transaction(() => game.ranks.earn(1, { tomato: 1 }));
    const { data } = await call(2, '/ranks?board=farming&who=everyone');
    assert.deepEqual(Object.keys(data.rows[0]).sort(), ['key', 'me', 'name', 'place', 'points']);
    assert.equal((await call(2, '/ranks/farm', { key: data.rows[0].key })).data.farm.name, 'Player 1');
    assert.equal((await call(2, '/ranks?board=nonsense')).data.board, 'farming');
  } finally {
    app.town.close();
    app.closeAllConnections();
    app.close();
  }
});
