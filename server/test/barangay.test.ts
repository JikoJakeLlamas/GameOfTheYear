import assert from 'node:assert/strict';
import { once } from 'node:events';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { WebSocket } from 'ws';
import { catalog, Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const { beds, crops, goals, minJobs, perDay, paid } = catalog.barangay;
const DAY = 86_400_000;
const tiles = beds.flatMap((b) => Array.from({ length: b.w * b.h }, (_, i) => ({ x: b.x + (i % b.w), y: b.y + Math.floor(i / b.w) })));

function setup() {
  const clock = { t: Date.UTC(2027, 2, 2, 2) }; // a Tuesday morning
  const game = oldFarms(new Game(':memory:', () => clock.t));
  game.weather.fixed = 'sunny';
  game.festivals.fixed = null;
  let n = 0;
  const join = (digit: string) => {
    game.register(digit.padStart(64, '0'), { name: `Tala ${digit}`, avatar });
    const id = game.authenticate(digit.padStart(64, '0'));
    const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `barangay-test-${++n}` });
    return { id, act, tend: (what: string, at: object = tiles[0]!) => act('tend', { what, ...at }).result as Record<string, any>, state: () => game.state(id) };
  };
  const bring = (vegetables: number) => game.db.prepare('INSERT INTO barangay_weeks VALUES (?, ?) ON CONFLICT DO UPDATE SET vegetables = excluded.vegetables').run(game.ranks.week(), vegetables);
  return { game, clock, join, bring };
}

test('everyone works on the same field, and the harvest is for everyone', () => {
  const { game, clock, join } = setup();
  const [a, b] = [join('1'), join('2')];
  const bag = a.state().inventory;
  const crop = catalog.crops[game.barangay.field(a.id).crops[0]!]!;
  const { plot } = a.tend('plant');
  assert.equal(plot.readyAt, clock.t + crop.growSeconds * 1000);
  assert.deepEqual(game.barangay.field(b.id).plots, [plot]);
  assert.throws(() => b.tend('plant'), code('already_planted'));
  assert.throws(() => b.tend('harvest'), code('not_ready'));
  const wet = b.tend('water');
  assert.equal(wet.plot.readyAt, plot.readyAt - wet.savedMs);
  assert.ok(wet.savedMs > 0);
  assert.throws(() => a.tend('water'), code('already_watered'));
  clock.t = wet.plot.readyAt;
  const got = a.tend('harvest');
  assert.deepEqual([got.plot, got.total, got.amount, got.goal], [null, crop.yield, crop.yield, 0]);
  assert.throws(() => b.tend('harvest'), code('nothing_planted'));
  assert.throws(() => b.tend('water'), code('nothing_planted'));
  assert.deepEqual(a.state().inventory, bag); // nothing went into the bag, and no seeds were needed
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM rank_points').get()!.n, 0);
  assert.equal(a.state().coins, catalog.starter.coins + 2);
  assert.ok(a.state().energy.amount < 100);
  assert.deepEqual(game.barangay.field(b.id).workers, [{ name: 'Tala 1', jobs: 2, me: false }, { name: 'Tala 2', jobs: 1, me: true }]);
  assert.throws(() => a.tend('dig'), code('bad_request'));
  for (const at of [{ x: 0, y: 0 }, { x: 1.5, y: 11 }, { x: '7', y: 11 }, {}, { x: 14, y: 11 }]) assert.throws(() => a.act('tend', { what: 'plant', ...at }), code('bad_tile'));
});

test('a day has its limits, and only the first jobs are paid', () => {
  const { clock, join } = setup();
  const a = join('1');
  for (let i = 0; i < perDay; i++) assert.equal(a.tend('plant', tiles[i]).coins, i < paid ? 1 : 0);
  assert.throws(() => a.tend('plant', tiles[perDay]), code('worked_enough'));
  assert.equal(a.state().barangay.today, perDay);
  clock.t += DAY;
  assert.equal(a.state().barangay.today, 0);
  assert.equal(a.tend('harvest').coins, 1);
  assert.equal(a.state().barangay.jobs, perDay + 1);
});

test('each goal rewards everyone who did enough, once', () => {
  const { game, join, bring } = setup();
  const [a, b, c] = [join('1'), join('2'), join('3')];
  for (let i = 0; i < minJobs; i++) a.tend('plant', tiles[i]);
  for (let i = 0; i < minJobs - 1; i++) b.tend('water', tiles[i]);
  assert.throws(() => a.act('barangay_reward'), code('no_reward'));
  bring(goals[0]!.vegetables - 1);
  game.db.exec('UPDATE barangay_plots SET ready_at = 0');
  const rev = a.state().rev;
  assert.equal(c.tend('harvest').goal, 1);
  assert.equal(a.state().rev, rev + 1); // so an open game notices
  assert.deepEqual([a, b, c].map((p) => p.state().barangay.waiting), [1, 0, 0]);
  assert.throws(() => b.act('barangay_reward'), code('no_reward'));
  b.tend('harvest', tiles[1]); // the last job it needed
  assert.equal(b.state().barangay.waiting, 1);
  const before = a.state();
  assert.deepEqual((a.act('barangay_reward').result as any).got, goals[0]!.items);
  assert.equal(a.state().coins, before.coins + goals[0]!.coins);
  assert.throws(() => a.act('barangay_reward'), code('no_reward'));
  bring(goals.at(-1)!.vegetables);
  assert.equal(a.state().barangay.waiting, goals.length - 1);
  a.act('barangay_reward');
  assert.equal(a.state().inventory.harvest_cart, 1);
  assert.equal(a.state().barangay.waiting, 0);
});

test('a new week starts from nothing, and an earned reward waits', () => {
  const { game, clock, join, bring } = setup();
  const a = join('1');
  for (let i = 0; i < minJobs; i++) a.tend('plant', tiles[i]);
  bring(goals[0]!.vegetables);
  const { crops: before, endsAt } = game.barangay.field(a.id);
  assert.ok(endsAt > clock.t && endsAt <= clock.t + 7 * DAY);
  assert.deepEqual([...before].sort(), [...crops].sort());
  clock.t = endsAt;
  const field = game.barangay.field(a.id);
  assert.deepEqual([field.total, field.workers.length, field.plots.length], [0, 0, minJobs]);
  assert.notDeepEqual(field.crops, before);
  assert.deepEqual(a.state().barangay, { jobs: 0, today: 0, claimed: 0, waiting: 1 });
  assert.equal(a.tend('harvest').produce, catalog.crops[before[0]!]!.produce); // what still stands there counts for the new week
  a.act('barangay_reward');
  assert.deepEqual(a.state().barangay, { jobs: 1, today: 1, claimed: 0, waiting: 0 });
  game.deletePlayer(a.id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM barangay_work').get()!.n, 0);
  assert.ok(game.db.prepare('SELECT count(*) AS n FROM barangay_plots').get()!.n);
});

test('beds do not overlap and grow known things', () => {
  assert.equal(new Set(tiles.map(({ x, y }) => `${x},${y}`)).size, tiles.length);
  for (const crop of crops) assert.ok(catalog.crops[crop], crop);
  for (const { items } of goals) for (const item of Object.keys(items)) assert.ok(catalog.items[item], item);
});

test('those who are there see each other work, apart from those in town', async () => {
  const game = oldFarms(new Game(':memory:'));
  const app = createApp(game, {});
  app.listen(0, '127.0.0.1');
  await once(app, 'listening');
  const { port } = app.address() as AddressInfo;
  const headers = (n: string) => ({ authorization: `Bearer ${n.padStart(64, '0')}` });
  const visit = async (n: string, at: string) => {
    game.register(n.padStart(64, '0'), { name: `Tala ${n}`, avatar });
    const socket = new WebSocket(`ws://127.0.0.1:${port}/v1/town${at}`, { headers: headers(n) });
    const heard: any[] = [];
    socket.on('message', (d) => heard.push(JSON.parse(String(d))));
    return {
      heard,
      next: async (t: string) => {
        for (let i = 0; i < 500; i++) {
          const found = heard.find((m) => m.t === t);
          if (found) return found;
          await new Promise((r) => setTimeout(r, 10));
        }
        throw new Error(`${n} never heard ${t}`);
      },
    };
  };
  try {
    const a = await visit('1', '?at=barangay');
    await a.next('welcome');
    const inTown = await visit('2', '');
    assert.equal((await inTown.next('welcome')).people.length, 0);
    const b = await visit('3', '?at=barangay');
    assert.equal((await b.next('welcome')).people[0].name, 'Tala 1');
    const res = await fetch(`http://127.0.0.1:${port}/v1/actions/tend`, { method: 'POST', headers: headers('3'), body: JSON.stringify({ requestId: 'barangay-live', what: 'plant', ...tiles[0] }) });
    assert.equal(res.status, 200);
    const news = await a.next('field');
    assert.deepEqual([news.x, news.y, news.total], [tiles[0]!.x, tiles[0]!.y, 0]);
    assert.ok(news.plot.crop);
    assert.ok(!inTown.heard.some((m) => m.t === 'field'));
    const field: any = await (await fetch(`http://127.0.0.1:${port}/v1/barangay`, { headers: headers('2') })).json();
    assert.equal(field.plots.length, 1);
    const refused = new WebSocket(`ws://127.0.0.1:${port}/v1/town?at=moon`, { headers: headers('1') });
    refused.on('error', () => {});
    const [, answer] = (await once(refused, 'unexpected-response')) as [unknown, { statusCode: number }];
    assert.equal(answer.statusCode, 404);
  } finally {
    app.town.close();
    app.closeAllConnections();
    app.close();
  }
});
