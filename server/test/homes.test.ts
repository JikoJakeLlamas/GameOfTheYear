import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const { tiers } = catalog.house;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: {} });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `homes-test-${++n}` });
  const rich = () => {
    game.db.exec('UPDATE players SET coins = 500000');
    game.addItem(id, 'wood', 500);
  };
  return { clock, game, id, act, rich, house: () => game.state(id).house };
}

test('a house grows step by step, and takes coins, wood and time', () => {
  const { clock, game, id, act, rich, house } = setup();
  assert.deepEqual([house().tier, house().doneAt], [1, null]);
  assert.throws(() => act('grow_house', { tier: 2 }), code('not_enough_items'));
  game.addItem(id, 'wood', tiers[1]!.wood);
  assert.throws(() => act('grow_house', { tier: 2 }), code('not_enough_coins'));
  assert.equal(game.state(id).inventory.wood, tiers[1]!.wood);
  rich();
  for (const tier of [1, 3, '2', undefined]) assert.throws(() => act('grow_house', { tier }), code('bad_request'));
  act('grow_house', { tier: 2 });
  assert.equal(game.state(id).coins, 500000 - tiers[1]!.price);
  assert.equal(house().tier, 1);
  assert.throws(() => act('grow_house', { tier: 2 }), code('still_building'));
  clock.t = house().doneAt!;
  assert.deepEqual([house().tier, house().doneAt], [2, null]);
  for (const tier of [3, 4]) {
    act('grow_house', { tier });
    clock.t = house().doneAt!;
  }
  assert.equal(house().tier, tiers.length);
  assert.throws(() => act('grow_house', { tier: 5 }), code('biggest_house'));
  assert.equal(game.publicFarm(id, true)!.house.tier, 4);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM houses').get()!.n, 0);
});

test('a bigger house has more room, a door in the middle and better sleep', () => {
  const { clock, game, id, act, rich, house } = setup();
  rich();
  act('buy', { item: 'house_plant', qty: 5 });
  const plant = (x: number, y: number) => act('place_furniture', { kind: 'house_plant', x, y, turn: 0 });
  assert.throws(() => plant(11, 0), code('bad_tile'));
  act('grow_house', { tier: 2 });
  assert.throws(() => plant(11, 0), code('bad_tile'));
  clock.t = house().doneAt!;
  plant(11, 6);
  plant(4, 7);
  assert.throws(() => plant(5, 7), code('blocks_door'));
  assert.throws(() => plant(6, 7), code('blocks_door'));
  plant(7, 7);
  assert.throws(() => plant(12, 0), code('bad_tile'));
  game.db.exec('UPDATE players SET energy = 0, energy_at = ' + clock.t);
  assert.equal(act('sleep').result.energy, catalog.room.sleep.energy + tiers[1]!.moreSleep);
});
