import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms, wideLand } from './helpers.ts';

const code = (c: string) => ({ code: c });
const at = (kind: string) => catalog.buildings[kind]!.start!;
wideLand(); // land.test.ts is about the real sizes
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

test('a new farm is empty: the player builds the house, and plows the first field', () => {
  const { act, game, id, layout } = setup();
  act('settle', { house: { x: 7, y: 5 } });
  assert.deepEqual([layout().settled, layout().places.house, Object.keys(layout().places)], [true, { x: 7, y: 5 }, ['house', 'mailbox', 'market', 'orders']]);
  assert.deepEqual(game.state(id).ground.kinds, {}, 'nothing is plowed');
  assert.equal(game.state(id).quests.guide!.id, 'plow');
  assert.throws(() => act('plant', { x: 8, y: 12, crop: 'tomato' }), code('not_field'));
  act('lay_ground', { kind: 'dirt', tiles: [[1, 12], [2, 12]] });
  act('lay_ground', { kind: 'soil', tiles: [[8, 12], [9, 12]] });
  assert.equal(game.state(id).quests.guide!.amount, 2, 'only the plowed tiles count');
  const { result, state } = act('lay_ground', { kind: 'soil', tiles: [[8, 12], [8, 13], [9, 13], [10, 13], [11, 13], [12, 13]] }) as any;
  assert.deepEqual([result.laid, result.quests.map((q: any) => q.text), state.quests.guide.id], [5, ['Plow 6 tiles'], 'plant']);
  act('plant', { x: 8, y: 12, crop: 'tomato' });
  assert.equal(game.state(id).quests.guide!.amount, 1);
});

test('games from before also send a place for the field, and get it', () => {
  const { act, game, id, settle, layout } = setup();
  assert.deepEqual(layout(), { settled: false, places: { house: at('house'), mailbox: at('mailbox'), market: at('market'), orders: at('orders') } });
  assert.deepEqual([game.state(id).animals, game.state(id).ranch, game.state(id).greenhouse.step], [[], { barn: 0, fence: 1 }, 0]);
  settle({ x: 40, y: -4 }, { x: -8, y: 5 });
  assert.deepEqual([layout().settled, layout().places.house, 'field' in layout().places], [true, { x: 40, y: -4 }, false]);
  assert.equal(game.state(id).ground.kinds.soil!.length, 2 * 12 * 8);
  assert.deepEqual(game.publicFarm(id, true)!.ground, game.state(id).ground);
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
  const { act, clock, game, id, place, settle, layout } = setup();
  game.db.exec('UPDATE players SET coins = 50000');
  settle(at('house'), { x: 4, y: 8 });
  const lay = (kind: string, ...tiles: number[][]) => act('lay_ground', { kind, tiles }).result;
  const soil = () => game.state(id).ground.kinds.soil!.length / 2;
  act('plant', { x: 5, y: 9, crop: 'tomato' });
  act('place_decor', { x: 1, y: 18, kind: 'path' });
  assert.throws(() => place('house', 0, 16), code('things_in_way'));
  assert.throws(() => place('house', 4, 7), code('things_in_way'), 'crops grow there');
  assert.throws(() => place('field', 8, 8), code('not_built'), 'the field has no fixed shape');
  assert.throws(() => lay('grass', [5, 9]), code('tile_occupied'));
  // Buildings may stand on the field, which then gets smaller.
  place('house', 11, 8);
  assert.equal(soil(), 96 - 5 * 4);
  place('house', at('house').x, at('house').y);
  clock.t += 300_000;
  act('harvest', { x: 5, y: 9 });
  // More land can be plowed, and the gate moves south with the fence.
  act('expand_land', { land: 2 });
  assert.deepEqual(lay('soil', [0, 20], [4, 22], [5, 27]), { kind: 'soil', qty: 2, laid: 2, quests: [], help: 0 });
  act('plant', { x: 0, y: 20, crop: 'tomato' });
  assert.throws(() => act('plant', { x: 4, y: 22, crop: 'tomato' }), code('bad_tile'), 'the market still stands there');
  place('market', 3, 27);
  lay('soil', [4, 22]);
  act('plant', { x: 4, y: 22, crop: 'tomato' });
  assert.throws(() => place('house', 8, 24), code('gate_in_way'));
  assert.deepEqual(layout().places.house, at('house'));
});

test('farm work gives levels, and a llama comes at level 5', () => {
  const { act, game, id, settle } = setup();
  settle(at('house'), at('field'));
  assert.deepEqual(game.state(id).level, { level: 1, points: 0, from: 0, to: 40 });
  act('plant', { x: 5, y: 11, crop: 'tomato' });
  assert.deepEqual(game.state(id).level, { level: 1, points: 1, from: 0, to: 40 });
  const reach = (points: number, x: number) => {
    game.db.prepare('UPDATE players SET points = ?').run(points - 1);
    return act('plant', { x, y: 12, crop: 'tomato' }) as { result: { level?: number; came?: string[] } };
  };
  assert.deepEqual([reach(39, 5).result.level, reach(40, 6).result.level], [undefined, 2]);
  assert.deepEqual([reach(240, 7).result.came, game.state(id).animals.length], [[], 0]);
  const { level, came } = reach(400, 8).result;
  assert.deepEqual([level, came, game.state(id).animals.map((a) => a.kind)], [5, ['llama'], ['llama']]);
  assert.deepEqual(reach(600, 9).result.came, []);
  game.db.prepare('UPDATE players SET points = 9999999').run();
  assert.deepEqual([game.state(id).level.level, game.state(id).level.to], [catalog.levels.most, null]);
});

test('levels that take twice the points leave everyone at the level they had', () => {
  const { game, id } = setup(true);
  const { from } = game.state(id).level;
  for (const [points, level] of [[0, 1], [19, 1], [20, 2], [200, 5], [299, 5], [300, 6]] as const) {
    game.db.prepare('UPDATE players SET points = ?').run(points);
    game.db.exec("DELETE FROM quest_progress WHERE quest = 'plow'; PRAGMA user_version = 15");
    (game as unknown as { migrate(): void }).migrate();
    assert.equal(game.state(id).level.level, level, `${points} points of before`);
    assert.equal(game.state(id).quests.guide!.id, 'plant', 'and nobody has to learn to plow again');
  }
  assert.equal(from, game.levels.needs(5));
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
  assert.equal(game.state(id).ground.kinds.soil!.length, 2 * (catalog.land[0]!.soil / 2), 'the usual field, plowed for them');
  assert.ok(game.state(id).ground.most.soil > 300, 'and they may plow as much as they had');
  act('lay_ground', { kind: 'soil', tiles: [[19, 0]] });
  act('plant', { x: 19, y: 0, crop: 'tomato' });
});

test('the player plows and paves tile by tile, up to what the land allows', () => {
  const { act, game, id, place, settle } = setup();
  settle(at('house'), at('field'));
  const lay = (kind: unknown, tiles: unknown) => act('lay_ground', { kind, tiles }).result as { laid: number; problem?: string };
  const row = (n: number, y: number, x = -8) => Array.from({ length: n }, (_, i) => [x + i, y]);
  const count = (kind: string) => (game.state(id).ground.kinds[kind]?.length ?? 0) / 2;
  const { soil, paths } = catalog.land[0]!;
  assert.deepEqual(game.state(id).ground.most, { soil, paths });
  assert.deepEqual([lay('soil', [-6, -5, -4, -3].flatMap((y) => row(30, y))).laid, count('soil')], [soil - 96, soil], 'only what is allowed');
  assert.throws(() => lay('soil', [[20, 0]]), code('soil_full'));
  // Give some back, and it can be plowed elsewhere.
  assert.equal(lay('grass', row(2, -6)).laid, 2);
  assert.equal(lay('soil', [[20, 0], [30, 0]]).laid, 2);
  act('plant', { x: 30, y: 0, crop: 'tomato' });
  assert.throws(() => lay('dirt', [[30, 0]]), code('tile_occupied'));
  // A path takes the place of soil, also in the gate, where nothing can be plowed.
  lay('dirt', [[20, 0], [gate.x, gate.y]]);
  lay('bricks', [[20, 0]]);
  assert.deepEqual([count('soil'), count('dirt'), count('bricks')], [soil - 1, 1, 1]);
  assert.throws(() => lay('soil', [[gate.x, gate.y]]), code('bad_tile'));
  assert.throws(() => lay('dirt', [[at('house').x, at('house').y], [-9, 0]]), code('bad_tile'));
  assert.throws(() => lay('grass', [[25, 0]]), code('nothing_here'));
  for (const [kind, tiles] of [['gold', [[0, 0]]], ['soil', []], ['soil', 7], ['soil', row(401, 0)], ['toString', [[0, 0]]], [undefined, [[0, 0]]]]) assert.throws(() => lay(kind, tiles), code('bad_request'));
  assert.throws(() => lay('soil', [['1', 0]]), code('bad_tile'));
  place('market', 19, 0);
  assert.equal(count('bricks'), 0, 'the market stands on it now');
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM ground').get()!.n, 0);
});

test('buildings can be turned, and the way in turns with them', () => {
  const { act, game, id, layout, settle } = setup();
  settle({ ...at('house'), turn: 1 }, { x: 20, y: 10 });
  assert.deepEqual(layout().places.house, { ...at('house'), turn: 1 });
  game.db.exec("UPDATE players SET coins = 50000; INSERT INTO buildings (player_id, kind) VALUES (1, 'chicken'), (1, 'well')");
  const place = (kind: string, x: number, y: number, turn?: unknown) => act('place_building', { kind, x, y, ...(turn === undefined ? {} : { turn }) });
  // The house is 5 wide and 4 deep. On its side it covers 4 by 5, with the door in the east.
  const { x, y } = at('house');
  assert.throws(() => place('well', x + 4, y + 1), code('too_close'));
  assert.throws(() => place('well', x + 2, y + 4), code('too_close'));
  place('well', x + 1, y + 5);
  // A pen opens to the west; turned once to the south, twice to the east.
  place('chicken', 40, 5, 1);
  assert.equal(game.layout.isOpen(id, 44, 12), false);
  assert.equal(game.layout.isOpen(id, 46, 6), true);
  assert.throws(() => place('well', 41, 13), code('too_close'));
  place('well', 37, 6);
  place('chicken', 40, 5);
  assert.deepEqual(layout().places.chicken, { x: 40, y: 5, turn: 1 }, 'it stays turned');
  place('chicken', 40, 5, 0);
  assert.deepEqual(layout().places.chicken, { x: 40, y: 5 });
  for (const turn of [4, -1, 0.5, '1', null]) assert.throws(() => place('chicken', 40, 5, turn === null ? 'x' : turn), code('bad_tile'));
});

test('many tiles are planted and harvested at once, each as if done alone', () => {
  const one = setup();
  const many = setup();
  const tiles = Array.from({ length: 10 }, (_, i) => [4 + i, 10]);
  for (const { act, clock, game, settle } of [one, many]) {
    settle(at('house'), at('field'));
    game.addItem(1, 'tomato_seed', 20);
    if (game === many.game) {
      const { result } = act('work_field', { what: 'plant', crop: 'tomato', tiles: [...tiles, [4, 10], [25, 0]] });
      assert.deepEqual([(result as unknown as { done: number }).done, (result as { quests: unknown[] }).quests.length], [10, 1]);
    } else for (const [x, y] of tiles) act('plant', { x, y, crop: 'tomato' });
    game.db.exec('UPDATE plantings SET pest = NULL, pest_at = NULL');
    assert.throws(() => act('work_field', { what: 'harvest', tiles }), code('not_ready'));
    clock.t += 300_000;
    if (game === many.game) assert.deepEqual((act('work_field', { what: 'harvest', tiles }).result as unknown as { items: object }).items, { tomato: 20 });
    else for (const [x, y] of tiles) act('harvest', { x, y });
  }
  const look = ({ game }: typeof one) => {
    const { coins, inventory, energy, level, plantings, quests } = game.state(1);
    return { coins, inventory, energy, level, plantings, quests };
  };
  assert.deepEqual(look(many), look(one));
  // Without enough seeds, as many as there are.
  const { act, game } = many;
  game.db.exec("UPDATE inventory SET qty = 3 WHERE item = 'tomato_seed'");
  const { done, ranOut } = act('work_field', { what: 'plant', crop: 'tomato', tiles }).result as unknown as { done: number; ranOut: boolean };
  assert.deepEqual([done, ranOut, game.state(1).plantings.length], [3, true, 3]);
  assert.throws(() => act('work_field', { what: 'plant', crop: 'tomato', tiles: [[8, 10]] }), code('not_enough_items'));
  assert.throws(() => act('work_field', { what: 'plant', crop: 'gold', tiles }), code('unknown_crop'));
  for (const bad of [{ what: 'sell', tiles }, { what: 'harvest', tiles: [] }, { what: 'harvest' }, { what: 'harvest', tiles: Array(201).fill([0, 0]) }]) assert.throws(() => act('work_field', bad), code('bad_request'));
  assert.throws(() => act('work_field', { what: 'harvest', tiles: [null] }), code('bad_tile'));
});

test('decorations, trees and whole plots with their crops can be moved for free', () => {
  const { act, clock, game, id, settle } = setup();
  settle(at('house'), at('field')); // soil from (4,10) to (15,17)
  const move = (fx: number, fy: number, x: unknown, y: unknown) => act('move_thing', { from: { x: fx, y: fy }, to: { x, y } });
  const things = () => game.state(id);
  game.addItem(id, 'lamp', 1);
  act('place_decor', { x: 20, y: 3, kind: 'lamp' });
  const { coins } = things();
  move(20, 3, 25, 4);
  assert.equal(things().coins, coins);
  assert.deepEqual(things().decor, [{ x: 25, y: 4, kind: 'lamp' }]);
  assert.throws(() => move(20, 3, 21, 3), code('nothing_here'));
  assert.throws(() => move(25, 4, 25, 4), code('bad_request'));
  for (const [x, y] of [[8, 3], [yard.x - 1, 0], [gate.x, gate.y], [1.5, 2], ['3', 1]]) assert.throws(() => move(25, 4, x, y), code('bad_tile'));

  game.addItem(id, 'mango_sapling', 1);
  act('plant_tree', { x: 22, y: 3, kind: 'mango' });
  const tree = things().trees[0]!;
  assert.throws(() => move(22, 3, 25, 4), code('tile_occupied'));
  clock.t += 60_000;
  move(22, 3, 23, 3);
  assert.deepEqual(things().trees, [{ ...tree, x: 23 }], 'it goes on growing');

  // The field moves one tile to the right, over most of its own place.
  for (const x of [4, 5, 15]) act('plant', { x, y: 10, crop: 'tomato' });
  const crop = things().plantings.map((c) => [c.x, c.y, c.readyAt]);
  move(4, 10, 5, 10);
  assert.deepEqual(things().plantings.map((c) => [c.x, c.y, c.readyAt]).sort(), crop.map(([x, y, r]) => [Number(x) + 1, y, r]).sort());
  const soil = things().ground.kinds.soil!;
  assert.equal(soil.length, 2 * 96);
  assert.ok(!soil.some((v, i) => i % 2 === 0 && (v < 5 || v > 16)));
  assert.throws(() => move(5, 10, 5, 5), code('bad_tile'), 'not into the house');
  act('place_decor', { x: 25, y: 12, kind: 'path' });
  assert.throws(() => move(5, 10, 14, 10), code('tile_occupied'));
  // Of a path only one tile goes along.
  act('lay_ground', { kind: 'dirt', tiles: [[30, 2], [31, 2], [32, 2]] });
  move(31, 2, 31, 5);
  assert.deepEqual(things().ground.kinds.dirt, [30, 2, 32, 2, 31, 5]);
  assert.throws(() => move(30, 2, 5, 10), code('tile_occupied'));
});

test('trees are cut down for wood, and some are only for looks', () => {
  const { act, clock, game, id, settle } = setup();
  settle(at('house'), at('field'));
  const { price, young, wood } = catalog.cutting;
  const have = () => [game.state(id).coins, game.state(id).inventory.wood ?? 0];
  game.db.prepare('UPDATE players SET coins = 1000').run();
  act('place_decor', { x: 25, y: 4, kind: 'pine_tree' });
  assert.deepEqual(have(), [1000 - catalog.decor.pine_tree!.price!, 0]);
  const [coins] = have();
  assert.equal((act('cut_tree', { x: 25, y: 4 }).result as { qty: number }).qty, wood.pine_tree);
  assert.deepEqual(have(), [coins! - price, wood.pine_tree]);
  assert.deepEqual(game.state(id).decor, []);
  assert.throws(() => act('cut_tree', { x: 25, y: 4 }), code('nothing_here'));
  act('place_decor', { x: 25, y: 4, kind: 'path' });
  assert.throws(() => act('cut_tree', { x: 25, y: 4 }), code('nothing_here'), 'a path is no tree');
  game.addItem(id, 'mango_sapling', 2);
  act('plant_tree', { x: 22, y: 3, kind: 'mango' });
  act('plant_tree', { x: 23, y: 3, kind: 'mango' });
  assert.equal((act('cut_tree', { x: 22, y: 3 }).result as { qty: number }).qty, young);
  clock.t = Number(game.state(id).trees[0]!.grownAt);
  assert.equal((act('cut_tree', { x: 23, y: 3 }).result as { qty: number }).qty, wood.mango);
  act('sell', { item: 'wood', qty: 5 });
  game.db.prepare('UPDATE players SET coins = ?').run(price - 1);
  game.addItem(id, 'blossom_tree', 1);
  act('place_decor', { x: 26, y: 4, kind: 'blossom_tree' });
  assert.throws(() => act('cut_tree', { x: 26, y: 4 }), code('not_enough_coins'));
  assert.equal(game.state(id).decor.length, 2);
  for (const kind of [...Object.keys(catalog.trees), 'shade_tree', 'palm_tree']) assert.ok(wood[kind], kind);
});

test('trees that grew in the meadow can be cut or moved, each one once', () => {
  const { act, game, id, settle } = setup();
  settle(at('house'), at('field'));
  const { wood } = catalog.cutting;
  game.db.prepare('UPDATE players SET coins = 100000').run();
  const cut = (x: number, y: number, wild: unknown = 'shade_tree') => act('cut_tree', { x, y, wild }).result as { qty: number };
  assert.equal(cut(25, 3).qty, wood.shade_tree);
  assert.equal(cut(27, 2, 'blossom_tree').qty, wood.blossom_tree);
  assert.throws(() => cut(25, 3), code('nothing_here'));
  for (const wild of ['mango', 'pine_tree', 3, null]) assert.throws(() => cut(30, 3, wild), code('unknown_tree'));
  assert.throws(() => cut(8, 3), code('bad_tile'), 'the house stands there');
  const move = (from: number[], to: number[]) => act('move_thing', { from: { x: from[0], y: from[1] }, to: { x: to[0], y: to[1] }, wild: 'shade_tree' });
  move([26, 5], [30, 5]);
  assert.throws(() => move([26, 5], [31, 5]), code('nothing_here'));
  assert.throws(() => move([33, 14], [30, 5]), code('tile_occupied'));
  assert.deepEqual(game.state(id).decor, [{ x: 30, y: 5, kind: 'shade_tree' }]);
  assert.deepEqual(game.state(id).ground.felled, [27, 2, 25, 3, 26, 5]);
  assert.deepEqual(game.publicFarm(id, true)!.ground.felled, [27, 2, 25, 3, 26, 5]);
  // Never more than there can be.
  const { w, h } = catalog.land[0]!;
  const add = game.db.prepare('INSERT INTO felled VALUES (?, ?, 100)');
  for (let i = 3; i < (w * h) / 30 - 1; i++) add.run(id, i);
  cut(33, 14);
  assert.throws(() => cut(35, 15), code('nothing_here'));
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM felled').get()!.n, 0);
});
