import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';

const code = (c: string) => ({ code: c });
const { yard } = catalog.farm;

function setup() {
  const game = new Game(':memory:', () => 1_800_000_000_000);
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: {} });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `land-test-${++n}` });
  const places = () => game.state(id).layout.places as Record<string, { x: number; y: number } | null>;
  /** The farm as the last version of the game left it, then this one starts. */
  const update = (field = catalog.buildings.field!.start!) => {
    // The field was a building then.
    game.db.prepare("INSERT OR IGNORE INTO buildings (player_id, kind, x, y) VALUES (?, 'field', ?, ?)").run(id, field.x, field.y);
    game.db.exec('DELETE FROM ground; PRAGMA user_version = 12');
    (game as unknown as { migrate(): void }).migrate();
  };
  const build = (kind: string, x: number, y: number) => game.db.prepare('INSERT OR REPLACE INTO buildings (player_id, kind, x, y) VALUES (?, ?, ?, ?)').run(id, kind, x, y);
  return { game, id, act, places, update, build };
}

test('land is 30 by 30 at first, and each step adds 30 both ways', () => {
  assert.deepEqual(catalog.land.map((l) => [l.w, l.h]), [[30, 30], [60, 60], [90, 90], [120, 120], [150, 150]]);
  assert.deepEqual([yard.w, yard.h], [30, 30]);
  const { game, act, places } = setup();
  act('settle', { house: places().house, field: catalog.buildings.field!.start });
  game.db.exec('UPDATE players SET coins = 500000');
  for (const [i, { w, h }] of catalog.land.entries()) {
    const [east, south] = [yard.x + w - 1, yard.y + h - 1];
    if (i > 0) {
      const { tiles } = act('expand_land', { land: i + 1 }).result as { tiles: number };
      assert.equal(tiles, w * h - catalog.land[i - 1]!.w * catalog.land[i - 1]!.h);
    }
    act('place_decor', { x: east, y: south, kind: 'path' });
    act('place_decor', { x: yard.x + i, y: yard.y, kind: 'path' });
    for (const [x, y] of [[east + 1, south], [east, south + 1], [10, south]]) assert.throws(() => act('place_decor', { x, y, kind: 'path' }), code('bad_tile'));
  }
});

test('what fits a farm of 30 by 30 stays there', () => {
  const { act, game, places, update } = setup();
  act('settle', { house: places().house, field: catalog.buildings.field!.start });
  act('plant', { x: 5, y: 11, crop: 'tomato' });
  const [before, state] = [places(), game.state(1)];
  update();
  assert.deepEqual(game.state(1).ground, state.ground);
  assert.deepEqual(places(), before);
  assert.deepEqual(game.state(1).plantings, state.plantings);
});

test('older farms move into the new fence without losing anything', () => {
  const { act, build, game, id, places, update } = setup();
  act('settle', { house: places().house, field: catalog.buildings.field!.start });
  act('plant', { x: 5, y: 11, crop: 'tomato' });
  // As in the last version: a house and a field in the far east, and what stood by the old gate.
  build('house', 40, 0);
  build('field', 45, 10);
  build('market', 3, 22);
  build('cow', 30, 12);
  build('shed', -7, -5);
  game.db.exec('UPDATE plantings SET x = 46, y = 12');
  const put = game.db.prepare('INSERT INTO decor (player_id, x, y, kind) VALUES (?, ?, ?, ?)');
  put.run(id, 50, 5, 'path');
  put.run(id, 0, 0, 'path');
  game.db.prepare("INSERT INTO trees (player_id, x, y, kind, planted_at, grown_at, ready_at) VALUES (?, 40, 20, 'mango', 1, 2, 3)").run(id);
  update();
  const now = places();
  assert.equal(now.cow, null, 'bought buildings wait for a place');
  assert.deepEqual(now.shed, { x: -7, y: -5 }, 'this one still fits');
  const inside = (x: number, y: number, w = 1, h = 1) => x >= yard.x && y >= yard.y && x + w <= yard.x + yard.w && y + h <= yard.y + yard.h;
  for (const kind of ['house', 'market', 'mailbox', 'orders']) {
    const { w, h } = catalog.buildings[kind]!;
    assert.ok(now[kind] && inside(now[kind].x, now[kind].y, w, h), kind);
  }
  const { plantings, decor, ground, trees, inventory } = game.state(id);
  assert.ok(!('field' in now));
  const { soil } = ground.kinds;
  assert.ok(soil!.length > 150, 'the field is plowed tiles now');
  assert.ok(soil!.some((x, i) => i % 2 === 0 && x === plantings[0]!.x && soil![i + 1] === plantings[0]!.y), 'crops come along with their field');
  for (let i = 0; i < soil!.length; i += 2) assert.ok(inside(soil![i]!, soil![i + 1]!));
  assert.deepEqual(decor.map((d) => [d.x, d.y]), [[0, 0]]);
  assert.equal(inventory.path, 1, 'the other one is in the bag');
  assert.ok(trees.length === 1 && inside(Number(trees[0]!.x), Number(trees[0]!.y)));
  // Everything can still be moved, so nothing stands in another thing's way.
  for (const kind of ['house', 'market', 'mailbox', 'orders', 'shed']) act('place_building', { kind, ...now[kind]! });
  game.db.exec('UPDATE players SET coins = 50000');
  act('expand_land', { land: 2 });
  act('place_building', { kind: 'cow', x: 30, y: 12 });
});

test('a full farm from before still gets its house, field and market', () => {
  const { build, game, id, places, update } = setup();
  game.db.exec("UPDATE players SET settled = 1; DELETE FROM buildings");
  for (const [kind, { old }] of Object.entries(catalog.buildings)) if (old) build(kind, old.x, old.y);
  build('house', 55, 20);
  build('field', 45, 16);
  update();
  const all = places();
  for (const [kind, { price }] of Object.entries(catalog.buildings)) if (price === undefined && kind !== 'field') assert.ok(all[kind], kind);
  assert.ok(game.state(id).ground.kinds.soil!.length > 100);
  assert.ok(Object.keys(all).length >= 15 && Object.values(all).some((p) => p === null));
  assert.ok(game.state(id));
});
