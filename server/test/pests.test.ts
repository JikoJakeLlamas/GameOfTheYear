import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const MINUTE = 60_000;

function setup() {
  const clock = { t: Date.parse('2027-02-01T02:00:00Z') };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  game.weather.fixed = 'sunny';
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: {} });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `pests-test-${++n}` });
  const graduate = () => {
    for (const q of catalog.quests.guide) game.db.prepare('INSERT OR REPLACE INTO quest_progress (player_id, day, quest, amount, done) VALUES (?, 0, ?, ?, 1)').run(id, q.id, q.qty);
  };
  game.db.exec("UPDATE players SET coins = 5000; UPDATE inventory SET qty = 99 WHERE item = 'tomato_seed'");
  game.random = () => 0;
  return { clock, game, id, act, graduate, at: (x: number) => game.state(id).plantings.find((p) => p.x === x)! as Record<string, unknown> };
}

test('bugs come only after the first quests, a few at a time, and not near a scarecrow', () => {
  const { act, graduate, at } = setup();
  act('plant', { x: 0, y: 8, crop: 'tomato' });
  assert.equal(at(0).pest, null);
  graduate();
  act('place_decor', { kind: 'scarecrow', x: 15, y: 9 });
  act('plant', { x: 11, y: 8, crop: 'tomato' });
  assert.equal(at(11).pest, null);
  for (const x of [1, 2, 3, 4]) act('plant', { x, y: 8, crop: 'tomato' });
  assert.deepEqual([1, 2, 3, 4].map((x) => Boolean(at(x).pest)), [true, true, true, false]);
  assert.ok(Number(at(1).pestAt) > Number(at(1).plantedAt) && Number(at(1).pestAt) < Number(at(1).readyAt));
});

test('they eat half of a harvest, unless they are chased away', () => {
  const { clock, act, graduate, at } = setup();
  graduate();
  for (const x of [1, 2]) act('plant', { x, y: 8, crop: 'tomato' });
  assert.throws(() => act('shoo', { x: 1, y: 8 }), code('no_pests'));
  clock.t += 2 * MINUTE;
  act('shoo', { x: 1, y: 8 });
  assert.equal(at(1).pest, null);
  assert.throws(() => act('shoo', { x: 1, y: 8 }), code('no_pests'));
  assert.throws(() => act('shoo', { x: 'a', y: 8 }), code('bad_tile'));
  clock.t += 4 * MINUTE;
  const { result: clean } = act('harvest', { x: 1, y: 8 }) as { result: { qty: number; eaten: number } };
  assert.deepEqual([clean.qty, clean.eaten], [2, 0]);
  const { result: bitten } = act('harvest', { x: 2, y: 8 }) as { result: { qty: number; eaten: number } };
  assert.deepEqual([bitten.qty, bitten.eaten], [1, 1]);
});

test('the spray clears the field once, and is not wasted', () => {
  const { clock, act, graduate, at, game, id } = setup();
  graduate();
  act('buy', { item: 'pest_spray', qty: 1 });
  for (const x of [1, 2]) act('plant', { x, y: 8, crop: 'tomato' });
  assert.throws(() => act('spray'), code('no_pests'));
  clock.t += 4 * MINUTE;
  assert.equal((act('spray').result as unknown as { cleared: number }).cleared, 2);
  assert.equal(at(1).pest, null);
  assert.equal(game.state(id).inventory.pest_spray, undefined);
  game.db.prepare("UPDATE plantings SET pest = 'snail', pest_at = ?").run(clock.t);
  assert.throws(() => act('spray'), code('not_enough_items'));
});

test('a friend who harvests picks the bugs off first', () => {
  const { clock, act, graduate, game, id } = setup();
  graduate();
  act('plant', { x: 1, y: 8, crop: 'tomato' });
  clock.t += 6 * MINUTE;
  assert.deepEqual(game.transaction(() => game.harvestFor(id, 'harvest', { x: 1, y: 8 })), { item: 'tomato', qty: 2 });
});
