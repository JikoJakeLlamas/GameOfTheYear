import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const { steps, plants } = catalog.greenhouse;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: {} });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `glass-test-${++n}` });
  const give = (coins: number, wood = 0) => {
    game.db.prepare('UPDATE players SET coins = ? WHERE id = ?').run(coins, id);
    if (wood) game.addItem(id, 'wood', wood);
  };
  const build = () => {
    act('buy_building', { kind: 'greenhouse' });
    act('place_building', { kind: 'greenhouse', x: 32, y: 0 });
  };
  return { clock, game, id, act, build, give, state: () => game.state(id) };
}

test('it is built once and then grows step by step, for coins and wood', () => {
  const { act, build, give, state } = setup();
  assert.deepEqual(state().greenhouse, { step: 0, pots: [] });
  assert.throws(() => act('fill_pots', { plant: 'rose', pots: [0] }), code('repair_greenhouse'));
  give(steps[0]!.price - 1, 500);
  assert.throws(() => act('grow_greenhouse', { step: 1 }), code('not_built'));
  assert.throws(() => build(), code('not_enough_coins'));
  assert.equal(state().inventory.wood, 500, 'nothing is taken when it fails');
  for (const [i, { price, wood }] of steps.entries()) {
    give(price);
    const before = state().inventory.wood!;
    if (i === 0) build();
    else {
      assert.throws(() => act('grow_greenhouse', { step: i + 2 }), code('bad_request'));
      act('grow_greenhouse', { step: i + 1 });
    }
    assert.deepEqual([state().greenhouse.step, state().coins, before - state().inventory.wood!], [i + 1, 0, wood]);
  }
  assert.throws(() => act('grow_greenhouse', { step: steps.length + 1 }), code('best_already'));
});

test('pots are filled together and everything ripe is cut at once', () => {
  const { clock, act, build, give, state } = setup();
  give(steps[0]!.price + 1000, steps[0]!.wood);
  build();
  for (const pots of [[], [0, 0], [-1], [steps[0]!.pots], [0.5], ['0'], 'all', undefined]) assert.throws(() => act('fill_pots', { plant: 'rose', pots }), code('bad_request'));
  assert.throws(() => act('fill_pots', { plant: 'tomato', pots: [0] }), code('unknown_plant'));
  const { lavender, rose } = plants;
  act('fill_pots', { plant: 'lavender', pots: [0, 1] });
  act('fill_pots', { plant: 'rose', pots: [4] });
  assert.equal(state().coins, 1000 - 2 * lavender!.price - rose!.price);
  assert.throws(() => act('fill_pots', { plant: 'rose', pots: [3, 4] }), code('pot_taken'));
  assert.equal(state().greenhouse.pots.length, 3, 'a taken pot stops the whole order');
  give(plants.orchid!.price * 2 - 1);
  assert.throws(() => act('fill_pots', { plant: 'orchid', pots: [2, 3] }), code('not_enough_coins'));
  clock.t += lavender!.growSeconds * 1000 - 1;
  assert.throws(() => act('cut_pots'), code('not_ready'));
  clock.t += 1;
  const { result } = act('cut_pots');
  assert.deepEqual([result.items, result.qty, result.found], [{ lavender: 2 * lavender!.yield }, 2 * lavender!.yield, ['lavender']]);
  assert.deepEqual(state().greenhouse.pots.map((p) => p.pot), [4]);
  assert.equal(state().album.deeds.cut_pots, 2 * lavender!.yield);
});

test('longer waits earn more for each pot, and visitors only see how big it is', () => {
  const { game, id, act, build, give } = setup();
  const profit = Object.values(plants).sort((a, b) => a.growSeconds - b.growSeconds).map((p) => p.yield * catalog.items[p.produce]!.sellPrice! - p.price);
  assert.deepEqual(profit, [...profit].sort((a, b) => a - b));
  give(steps[0]!.price + 500, steps[0]!.wood);
  build();
  act('fill_pots', { plant: 'rose', pots: [0] });
  const farm = game.publicFarm(id, false)!;
  assert.deepEqual(farm.ranch, { barn: 1, fence: 1, greenhouse: 1 });
  assert.ok(!JSON.stringify(farm).includes('rose'));
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT (SELECT count(*) FROM pots) + (SELECT count(*) FROM greenhouses) AS n').get()!.n, 0);
});
