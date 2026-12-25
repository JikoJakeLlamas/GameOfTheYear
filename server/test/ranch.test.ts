import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const { barn, fence } = catalog.ranch;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t), false);
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: {} });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `ranch-test-${++n}` });
  const build = (kind: string) => {
    act('buy_building', { kind });
    act('place_building', { kind, ...catalog.buildings[kind]!.old });
  };
  return { game, id, act, build, ranch: () => game.state(id).ranch };
}

test('barn and fences are improved step by step for coins and wood', () => {
  const { act, build, game, id, ranch } = setup();
  assert.deepEqual(ranch(), { barn: 0, fence: 1 });
  assert.throws(() => act('improve', { what: 'fence', step: 2 }), code('not_enough_items'));
  game.addItem(id, 'wood', 500);
  assert.throws(() => act('improve', { what: 'fence', step: 2 }), code('not_enough_coins'));
  assert.equal(game.state(id).inventory.wood, 500);
  game.db.exec('UPDATE players SET coins = 50000');
  assert.throws(() => act('improve', { what: 'barn', step: 1 }), code('not_built'));
  for (const step of [0, 1, 3, '2', undefined]) assert.throws(() => act('improve', { what: 'fence', step }), code('bad_request'));
  for (const what of ['house', 'constructor', undefined]) assert.throws(() => act('improve', { what, step: 2 }), code('bad_request'));
  // Better fences do not bring a barn along.
  act('improve', { what: 'fence', step: 2 });
  assert.deepEqual(ranch(), { barn: 0, fence: 2 });
  build('barn');
  assert.deepEqual(ranch(), { barn: 1, fence: 2 });
  act('improve', { what: 'barn', step: 2 });
  assert.deepEqual(ranch(), { barn: 2, fence: 2 });
  assert.equal(game.state(id).coins, 50000 - catalog.buildings.barn!.price! - barn[1]!.price - fence[1]!.price);
  assert.equal(game.state(id).inventory.wood, 500 - catalog.buildings.barn!.wood! - barn[1]!.wood - fence[1]!.wood);
  act('improve', { what: 'barn', step: 3 });
  act('improve', { what: 'fence', step: 3 });
  assert.throws(() => act('improve', { what: 'barn', step: 4 }), code('best_already'));
  assert.deepEqual(game.publicFarm(id, true)!.ranch, { barn: 3, fence: 3, greenhouse: 0 });
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM ranches').get()!.n, 0);
});

test('a bigger barn has room for more, and good fences keep animals well', () => {
  const { act, build, game, id } = setup();
  game.db.exec('UPDATE players SET coins = 90000');
  game.addItem(id, 'wood', 500);
  const { max, perBarn } = catalog.animals.cow!;
  const buy = (n: number) => { for (let i = 0; i < n; i++) act('buy_animal', { kind: 'cow' }); };
  assert.throws(() => buy(1), code('no_pen'));
  act('buy_building', { kind: 'cow' });
  assert.throws(() => buy(1), code('no_pen'), 'it has no place yet');
  act('place_building', { kind: 'cow', x: 40, y: 10 });
  buy(max - perBarn!);
  assert.throws(() => buy(1), code('pen_full'));
  for (const [i, { more }] of barn.entries()) {
    if (i === 0) build('barn');
    else act('improve', { what: 'barn', step: i + 1 });
    buy((more - (barn[i - 1]?.more ?? -1)) * perBarn!);
    assert.equal(game.ranch.places(id, 'cow'), max + more * perBarn!);
    assert.throws(() => buy(1), code('pen_full'));
  }
  assert.equal(game.ranch.places(id, 'llama'), 1);
  assert.equal(game.ranch.illChance(id), catalog.vet.chance);
  act('improve', { what: 'fence', step: 2 });
  const better = game.ranch.illChance(id);
  act('improve', { what: 'fence', step: 3 });
  assert.ok(better < catalog.vet.chance && game.ranch.illChance(id) < better);
});
