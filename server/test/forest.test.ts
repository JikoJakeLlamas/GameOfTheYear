import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const { spots, kinds, regrowSeconds } = catalog.forest;

function setup() {
  const clock = { t: Date.UTC(2026, 11, 24, 4) };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  let n = 0;
  const join = (digit: string) => {
    const token = digit.padStart(64, '0');
    game.register(token, { name: `Tala ${digit}`, avatar });
    const id = game.authenticate(token);
    return { id, act: (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `forest-test-${++n}` }), state: () => game.state(id) };
  };
  return { game, clock, join, ...join('1') };
}

test('every spot gives its thing once, and again when it has grown back', () => {
  const { act, state, clock, game, join, id } = setup();
  const expected: Record<string, number> = {};
  spots.forEach(({ kind }, spot) => {
    const { item, qty } = kinds[kind]!;
    expected[item] = (expected[item] ?? 0) + qty;
    assert.deepEqual([act('gather', { spot }).result.item, spot], [item, spot]);
  });
  for (const [item, qty] of Object.entries(expected)) assert.equal(state().inventory[item], qty, item);
  assert.equal(state().energy.amount, 100 - spots.length);
  assert.throws(() => act('gather', { spot: 0 }), code('not_grown_back'));
  join('2').act('gather', { spot: 0 }); // everyone finds their own
  clock.t += regrowSeconds * 1000;
  act('gather', { spot: 0 });
  for (const spot of [-1, spots.length, 1.5, '0', null]) assert.throws(() => act('gather', { spot }), code('unknown_spot'));
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM forest_spots').get()!.n, 1);
});

test('spots stand apart from each other and hold known things', () => {
  assert.equal(new Set(spots.map(({ x, y }) => `${x},${y}`)).size, spots.length);
  for (const { kind } of spots) assert.ok(catalog.items[kinds[kind]!.item]?.sellPrice, kind);
});

test('decorations without a price must be made first', () => {
  const { act, state, game, id, clock } = setup();
  const made = Object.keys(catalog.decor).filter((kind) => catalog.decor[kind]!.price === undefined && catalog.craft.recipes[kind]);
  assert.ok(made.length >= 3);
  for (const [i, kind] of made.entries()) {
    assert.throws(() => act('place_decor', { kind, x: 5, y: 9 + i }), code('make_it_first'));
    assert.throws(() => act('buy', { item: kind, qty: 1 }), code('not_traded'));
    const { needs, seconds } = catalog.craft.recipes[kind]!;
    for (const [need, qty] of Object.entries(needs)) game.addItem(id, need, qty!);
    act('craft', { item: kind, qty: 1 });
    clock.t += seconds * 1000;
    act('take_crafts');
    const { coins } = state();
    act('place_decor', { kind, x: 5, y: 9 + i });
    assert.equal(state().coins, coins);
    act('remove_decor', { x: 5, y: 9 + i });
    assert.equal(state().inventory[kind], 1);
  }
});
