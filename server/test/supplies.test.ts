import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  game.weather.fixed = 'sunny';
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `supply-test-${++n}` });
  game.db.exec('UPDATE players SET coins = 5000');
  act('buy', { item: 'carrot_seed', qty: 20 });
  return { clock, game, id, act, state: () => game.state(id) };
}

test('fertilizer halves the wait, once for each crop', () => {
  const { act, clock, state } = setup();
  act('plant', { x: 9, y: 10, crop: 'carrot' });
  assert.throws(() => act('fertilize', { x: 9, y: 10 }), code('not_enough_items'));
  act('buy', { item: 'fertilizer', qty: 5 });
  clock.t += 200_000;
  act('fertilize', { x: 9, y: 10 });
  assert.equal(state().plantings[0]!.readyAt, clock.t + 200_000);
  assert.equal(state().plantings[0]!.fertilized, true);
  assert.throws(() => act('fertilize', { x: 9, y: 10 }), code('already_fertilized'));
  assert.throws(() => act('fertilize', { x: 10, y: 10 }), code('nothing_planted'));
  act('plant', { x: 10, y: 10, crop: 'carrot' });
  clock.t += 600_000;
  assert.throws(() => act('fertilize', { x: 10, y: 10 }), code('already_ripe'));
  assert.equal(state().inventory.fertilizer, 4);
});

test('crops planted next to a sprinkler grow faster', () => {
  const { act, clock, state } = setup();
  act('buy', { item: 'sprinkler', qty: 1 });
  const { coins } = state();
  act('place_decor', { kind: 'sprinkler', x: 9, y: 10 });
  assert.equal(state().coins, coins);
  act('plant', { x: 10, y: 11, crop: 'carrot' });
  act('plant', { x: 11, y: 10, crop: 'carrot' });
  const wait = (x: number) => Number(state().plantings.find((p) => p.x === x)!.readyAt) - clock.t;
  assert.equal(wait(11), 600_000);
  assert.equal(wait(10), 600_000 / catalog.supplies.sprinkler.growth);
});

test('the big basket takes ripe crops of one kind around, and is bought once', () => {
  const { act, clock, state } = setup();
  for (const [x, y] of [[9, 10], [10, 10], [8, 11], [11, 10]]) act('plant', { x, y, crop: 'carrot' });
  act('plant', { x: 9, y: 11, crop: 'tomato' });
  clock.t += 600_000;
  act('plant', { x: 8, y: 9, crop: 'carrot' });
  assert.throws(() => act('buy', { item: 'basket', qty: 2 }), code('already_owned'));
  act('buy', { item: 'basket', qty: 1 });
  assert.throws(() => act('buy', { item: 'basket', qty: 1 }), code('already_owned'));
  const energy = state().energy.amount;
  assert.equal(act('harvest', { x: 9, y: 10 }).result.qty, 9);
  assert.equal(energy - state().energy.amount, catalog.energy.costs.harvest);
  // Left: too far away, another crop, and one that is not ripe.
  assert.deepEqual(state().plantings.map((p) => [p.x, p.y]), [[8, 9], [11, 10], [9, 11]]);
});
