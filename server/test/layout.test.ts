import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const at = (kind: string) => catalog.buildings[kind]!.start!;
const { yard, gate } = catalog.farm;

function setup(old = false) {
  const clock = { t: 1_800_000_000_000 };
  const game = new Game(':memory:', () => clock.t);
  if (old) oldFarms(game, false);
  game.weather.fixed = 'sunny';
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: {} });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `layout-test-${++n}` });
  const settle = (house: object | null, field: object | null) => act('settle', { house, field });
  const place = (kind: string, x: number, y: number) => act('place_building', { kind, x, y });
  const layout = () => game.state(id).layout;
  return { clock, game, id, act, settle, place, layout };
}

test('a new farm has a house, a field and what it needs to trade, and no animals', () => {
  const { act, game, id, settle, layout } = setup();
  assert.deepEqual(layout(), { settled: false, places: { field: at('field'), house: at('house'), mailbox: at('mailbox'), market: at('market'), orders: at('orders') } });
  assert.deepEqual([game.state(id).animals, game.state(id).ranch, game.state(id).greenhouse.step], [[], { barn: 0, fence: 1 }, 0]);
  settle({ x: 40, y: -4 }, { x: -8, y: 5 });
  assert.deepEqual([layout().settled, layout().places.house, layout().places.field], [true, { x: 40, y: -4 }, { x: -8, y: 5 }]);
  assert.deepEqual(game.publicFarm(id, true)!.layout, layout());
  assert.throws(() => settle(at('house'), at('field')), code('bad_request'), 'only once');
  act('plant', { x: -8, y: 5, crop: 'tomato' });
  act('plant', { x: 3, y: 12, crop: 'tomato' });
  for (const [x, y] of [[4, 5], [-8, 4], [0, 13], [19, 19]]) assert.throws(() => act('plant', { x, y, crop: 'tomato' }), code('not_field'));
  assert.throws(() => act('plant', { x: 41, y: -3, crop: 'tomato' }), code('bad_tile'));
  // Decorations go anywhere inside the fence, but not in a building or in the gate.
  act('place_decor', { x: 60, y: 24, kind: 'path' });
  for (const [x, y] of [[40, -4], [gate.x, gate.y], [yard.x - 1, 0], [61, 0], [0, 25], [0, -7]]) assert.throws(() => act('place_decor', { x, y, kind: 'path' }), code('bad_tile'));
});

test('buildings stay on the land, off the gate and apart from each other', () => {
  const { settle, layout } = setup();
  const good = at('field');
  for (const bad of [{ x: yard.x - 1, y: 1 }, { x: 57, y: 5 }, { x: 0, y: 21 }, { x: 1.5, y: 1 }, { x: '2', y: 1 }, {}, null, 7]) assert.throws(() => settle(bad as object, good), code('bad_tile'));
  for (const bad of [{ x: 50, y: 8 }, { x: 20, y: 18 }, { x: 0, y: -7 }, null]) assert.throws(() => settle(at('house'), bad), code('bad_tile'));
  assert.throws(() => settle({ x: 9, y: 19 }, { x: 20, y: 0 }), code('gate_in_way'));
  assert.throws(() => settle({ x: 1, y: 18 }, good), code('too_close'), 'the market stands there');
  assert.throws(() => settle({ x: 7, y: 6 }, good), code('too_close'), 'the row at the door stays free');
  assert.equal(layout().settled, false);
  settle({ x: 7, y: 5 }, good);
});

test('the Construction Company sells buildings, which then go anywhere', () => {
  const { act, game, id, place, settle, layout } = setup();
  settle(at('house'), at('field'));
  assert.throws(() => act('buy_building', { kind: 'barn' }), code('not_enough_items'));
  assert.throws(() => act('buy_building', { kind: 'cow' }), code('not_enough_coins'));
  for (const kind of ['house', 'field', 'market']) assert.throws(() => act('buy_building', { kind }), code('not_traded'));
  for (const kind of ['llama', 'toString', undefined]) assert.throws(() => act('buy_building', { kind }), code('unknown_building'));
  assert.throws(() => place('barn', 30, 5), code('not_built'));
  game.db.exec('UPDATE players SET coins = 50000');
  game.addItem(id, 'wood', 500);
  assert.throws(() => act('grow_greenhouse', { step: 1 }), code('not_built'));
  for (const [kind, { price }] of Object.entries(catalog.buildings)) if (price !== undefined) assert.equal(act('buy_building', { kind }).result.coins, -price);
  assert.throws(() => act('buy_building', { kind: 'barn' }), code('already_owned'));
  assert.equal(layout().places.barn, null);
  assert.equal(game.state(id).ranch.barn, 0, 'nothing works before it stands');
  assert.deepEqual([place('barn', 30, 5).result.moved, place('barn', 31, 6).result.moved], [false, true]);
  assert.deepEqual([layout().places.barn, game.state(id).ranch.barn, game.state(id).greenhouse.step], [{ x: 31, y: 6 }, 1, 1]);
  assert.throws(() => place('well', 32, 8), code('too_close'));
  // Animals are reached from the west, so that side stays free.
  place('chicken', 40, 6);
  assert.throws(() => place('hives', 36, 12), code('too_close'));
  place('hives', 35, 14);
  assert.throws(() => place('well', 38, 7), code('too_close'));
  act('buy_animal', { kind: 'chicken' });
  place('chicken', 45, 14);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM buildings').get()!.n, 0);
});

test('there is room for everything at once', () => {
  const { game, id, place, settle } = setup(true);
  assert.throws(() => settle(at('house'), at('field')), code('bad_request'));
  const all = Object.entries(catalog.buildings).filter(([, b]) => b.old);
  const add = game.db.prepare('INSERT OR IGNORE INTO buildings (player_id, kind) VALUES (?, ?)');
  for (const [kind] of all) add.run(id, kind);
  // Where things stood on farms from before is allowed for each of them.
  for (const [kind, { old }] of all) if (kind !== 'orders') place(kind, old!.x, old!.y);
});

test('moving never loses anything that grows or stands on the farm', () => {
  const { act, clock, game, place, settle, layout } = setup();
  game.db.exec('UPDATE players SET coins = 50000');
  settle(at('house'), { x: 4, y: 8 });
  act('plant', { x: 5, y: 9, crop: 'tomato' });
  act('place_decor', { x: 1, y: 18, kind: 'path' });
  assert.throws(() => place('field', 8, 8), code('crops_outside'));
  assert.throws(() => place('house', 0, 16), code('things_in_way'));
  place('field', 5, 9);
  clock.t += 300_000;
  act('harvest', { x: 5, y: 9 });
  place('field', 8, 8);
  // More land is field from side to side, and the gate moves south with the fence.
  act('expand_land', { land: 2 });
  act('plant', { x: 0, y: 20, crop: 'tomato' });
  assert.throws(() => act('plant', { x: 4, y: 22, crop: 'tomato' }), code('bad_tile'), 'the market still stands there');
  place('market', 3, 27);
  act('plant', { x: 4, y: 22, crop: 'tomato' });
  assert.throws(() => place('house', 8, 24), code('gate_in_way'));
  assert.deepEqual(layout().places.field, { x: 8, y: 8 });
});

test('farm work gives levels, and a llama comes at level 5', () => {
  const { act, game, id, settle } = setup();
  settle(at('house'), at('field'));
  assert.deepEqual(game.state(id).level, { level: 1, points: 0, from: 0, to: 20 });
  act('plant', { x: 5, y: 11, crop: 'tomato' });
  assert.deepEqual(game.state(id).level, { level: 1, points: 1, from: 0, to: 20 });
  const reach = (points: number, x: number) => {
    game.db.prepare('UPDATE players SET points = ?').run(points - 1);
    return act('plant', { x, y: 12, crop: 'tomato' }) as { result: { level?: number; came?: string[] } };
  };
  assert.deepEqual([reach(19, 5).result.level, reach(20, 6).result.level], [undefined, 2]);
  assert.deepEqual([reach(120, 7).result.came, game.state(id).animals.length], [[], 0]);
  const { level, came } = reach(200, 8).result;
  assert.deepEqual([level, came, game.state(id).animals.map((a) => a.kind)], [5, ['llama'], ['llama']]);
  assert.deepEqual(reach(300, 9).result.came, []);
  game.db.prepare('UPDATE players SET points = 9999999').run();
  assert.deepEqual([game.state(id).level.level, game.state(id).level.to], [catalog.levels.most, null]);
});

test('farms from before keep everything where it was, and their llama', () => {
  const { act, game, id, layout } = setup();
  for (const column of ['points', 'settled']) game.db.exec(`ALTER TABLE players DROP COLUMN ${column}`);
  game.db.exec("DELETE FROM buildings; PRAGMA user_version = 11; INSERT INTO quest_progress VALUES (1, 0, 'chicken', 1, 1)");
  game.nursery.born(id, 'llama');
  game.nursery.born(id, 'chicken');
  (game as unknown as { migrate(): void }).migrate();
  const { settled, places } = layout();
  assert.equal(settled, true);
  assert.deepEqual([places.house, places.chicken, places.barn, places.windmill], ['house', 'chicken', 'barn', 'windmill'].map((k) => catalog.buildings[k]!.old));
  for (const kind of ['cow', 'greenhouse', 'field']) assert.ok(!(kind in places), kind);
  assert.deepEqual([game.state(id).ranch, game.state(id).level.level], [{ barn: 1, fence: 1 }, 5]);
  assert.equal(game.db.prepare("SELECT done FROM quest_progress WHERE quest = 'coop'").get()!.done, 1);
  act('plant', { x: 19, y: 0, crop: 'tomato' });
});
