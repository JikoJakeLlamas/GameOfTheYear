import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const { room } = catalog;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `room-test-${++n}` });
  const coins = (to: number) => game.db.prepare('UPDATE players SET coins = ?').run(to);
  return { clock, game, id, act, coins };
}

test('a new home has a bed, and every piece in the catalog is for sale and fits', () => {
  const { game, id } = setup();
  assert.deepEqual(game.state(id).room.furniture, room.starter);
  assert.ok(room.starter.some((f) => f.kind === 'bed'));
  for (const [kind, { w, h }] of Object.entries(room.furniture)) {
    assert.ok(catalog.items[kind]?.buyPrice, kind);
    assert.ok(Math.max(w, h) <= room.h);
  }
});

test('furniture is bought, placed, turned and put away', () => {
  const { act, coins, game, id } = setup();
  assert.throws(() => act('place_furniture', { kind: 'sofa', x: 3, y: 0, turn: 0 }), code('not_enough_items'));
  coins(500);
  act('buy', { item: 'sofa', qty: 1 });
  act('buy', { item: 'round_rug', qty: 1 });
  assert.equal(game.state(id).coins, 500 - 90 - 30);
  assert.throws(() => act('place_furniture', { kind: 'sofa', x: 1, y: 1, turn: 0 }), code('tile_occupied'));
  assert.throws(() => act('place_furniture', { kind: 'sofa', x: 9, y: 4, turn: 0 }), code('bad_tile'));
  assert.throws(() => act('place_furniture', { kind: 'sofa', x: 3, y: 6, turn: 0 }), code('blocks_door'));
  for (const bad of [{ x: 1.5 }, { turn: 4 }, { turn: -1 }, { x: '3' }]) assert.throws(() => act('place_furniture', { kind: 'sofa', x: 3, y: 0, turn: 0, ...bad }), code('bad_tile'));
  for (const kind of ['tomato', 'constructor', null]) assert.throws(() => act('place_furniture', { kind, x: 3, y: 0, turn: 0 }), code('unknown_furniture'));
  // Turned, it covers one tile less to the side and one more down.
  act('place_furniture', { kind: 'sofa', x: 9, y: 4, turn: 1 });
  assert.throws(() => act('place_furniture', { kind: 'round_rug', x: 4, y: 3, turn: 0 }), code('tile_occupied'));
  act('place_furniture', { kind: 'round_rug', x: 8, y: 5, turn: 0 });
  assert.equal(game.state(id).inventory.sofa, undefined);
  // The sofa stands on the rug, so it goes first.
  assert.deepEqual(act('remove_furniture', { x: 9, y: 5 }).result.kind, 'sofa');
  assert.deepEqual(act('remove_furniture', { x: 9, y: 5 }).result.kind, 'round_rug');
  assert.throws(() => act('remove_furniture', { x: 9, y: 5 }), code('nothing_here'));
  assert.equal(game.state(id).inventory.sofa, 1);
});

test('sleeping gives energy, now and then, and only with a bed', () => {
  const { act, clock, game, id } = setup();
  assert.throws(() => act('sleep'), code('not_hungry'));
  const tire = () => game.db.prepare('UPDATE players SET energy = 10, energy_at = ?').run(clock.t);
  tire();
  assert.equal(act('sleep').result.energy, room.sleep.energy);
  tire();
  assert.throws(() => act('sleep'), code('not_sleepy'));
  clock.t = game.state(id).room.sleepAt;
  tire();
  act('remove_furniture', { x: 0, y: 0 });
  assert.throws(() => act('sleep'), code('no_bed'));
  act('place_furniture', { kind: 'bed', x: 0, y: 0, turn: 3 });
  act('sleep');
});

test('walls and floor, visitors, and erasing', () => {
  const { act, coins, game, id } = setup();
  const look = { walls: room.walls[1], floor: room.floors[2] };
  assert.throws(() => act('paint_room', { walls: room.walls[0], floor: room.floors[0] }), code('same_color'));
  assert.throws(() => act('paint_room', { walls: 'red', floor: room.floors[0] }), code('bad_color'));
  coins(5);
  assert.throws(() => act('paint_room', look), code('not_enough_coins'));
  coins(30);
  act('paint_room', look);
  assert.equal(game.state(id).coins, 5);
  assert.deepEqual(game.publicFarm(id, true)!.room, { ...look, furniture: room.starter, upstairs: [], stairs: null });
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT (SELECT count(*) FROM furniture) + (SELECT count(*) FROM rooms) AS n').get()!.n, 0);
});

test('a cottage has an upper floor with stairs that can be moved and changed', () => {
  const { act, clock, coins, game, id } = setup();
  const now = () => game.state(id).room;
  assert.equal(now().stairs, null);
  assert.throws(() => act('set_stairs', { x: 0, y: 4, turn: 0, design: 'wood' }), code('no_upstairs'));
  act('buy', { item: 'house_plant', qty: 1 });
  assert.throws(() => act('place_furniture', { kind: 'house_plant', x: 5, y: 5, turn: 0, storey: 2 }), code('no_upstairs'));
  coins(50000);
  game.addItem(id, 'wood', 100);
  act('grow_house', { tier: 2 });
  assert.equal(now().stairs, null);
  clock.t = game.state(id).house.doneAt!;
  const first = now().stairs!;
  assert.equal(first.design, 'wood');
  assert.deepEqual(now().stairs, first);

  coins(1000);
  // Turned 0, the steps cover (3,3) to (3,5), start at (3,6) and end next to (3,2).
  act('remove_furniture', { x: 4, y: 3 });
  const at = { x: 3, y: 3, turn: 0 };
  act('set_stairs', { ...at, design: 'wood' });
  assert.equal(game.state(id).coins, 1000);
  act('set_stairs', { ...at, design: 'carpet' });
  act('set_stairs', { ...at, design: 'wood' });
  act('set_stairs', { ...at, design: 'carpet' });
  assert.equal(game.state(id).coins, 850);
  act('buy', { item: 'house_plant', qty: 3 });
  const plant = (x: number, y: number, storey: unknown) => act('place_furniture', { kind: 'house_plant', x, y, turn: 0, storey });
  for (const storey of [1, 2]) assert.throws(() => plant(3, 4, storey), code('tile_occupied'));
  assert.throws(() => plant(3, 6, 1), code('blocks_stairs'));
  assert.throws(() => plant(3, 2, 2), code('blocks_stairs'));
  for (const storey of [0, 3, '2']) assert.throws(() => plant(8, 5, storey), code('bad_tile'));
  plant(3, 2, 1);
  plant(3, 6, 2);
  plant(5, 7, 2); // no door up there
  assert.deepEqual(now().upstairs.map((f) => [f.x, f.y]), [[3, 6], [5, 7]]);
  // What stands upstairs is in the way too.
  assert.throws(() => act('set_stairs', { x: 3, y: 4, turn: 0, design: 'wood' }), code('tile_occupied'));
  assert.throws(() => act('set_stairs', { x: 5, y: 5, turn: 2, design: 'wood' }), code('blocks_door'));
  assert.throws(() => act('set_stairs', { x: 3, y: 5, turn: 0, design: 'wood' }), code('bad_tile'));
  for (const bad of [{ design: 'gold' }, { design: null }]) assert.throws(() => act('set_stairs', { ...at, ...bad }), code('unknown_design'));
  for (const bad of [{ x: 1.5 }, { turn: 4 }, { y: '3' }]) assert.throws(() => act('set_stairs', { ...at, design: 'wood', ...bad }), code('bad_tile'));
  coins(10);
  assert.throws(() => act('set_stairs', { ...at, design: 'stone' }), code('not_enough_coins'));
  assert.equal(now().stairs!.design, 'carpet');
  assert.throws(() => act('remove_furniture', { x: 3, y: 6 }), code('nothing_here'));
  act('remove_furniture', { x: 3, y: 6, storey: 2 });
  assert.equal(game.publicFarm(id, true)!.room.stairs!.owned.length, 0);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM stairs').get()!.n, 0);
});
