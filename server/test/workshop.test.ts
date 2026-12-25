import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const { spots, spotPrices, recipes } = catalog.craft;

function setup() {
  const game = oldFarms(new Game(':memory:'));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `workshop-test-${++n}` });
  game.db.exec('UPDATE players SET coins = 5000');
  return { game, id, act, state: () => game.state(id) };
}

test('more spots let more batches cook at once', () => {
  const { game, id, act, state } = setup();
  game.addItem(id, 'tomato', 100);
  for (let i = 0; i < spots; i++) act('craft', { item: 'tomato_sauce', qty: 1 });
  assert.throws(() => act('craft', { item: 'tomato_sauce', qty: 1 }), code('spots_full'));
  for (const wrong of [spots, spots + 2, '4', null]) assert.throws(() => act('buy_spot', { spots: wrong }), code('bad_request'));
  act('buy_spot', { spots: spots + 1 });
  assert.equal(state().coins, 5000 - spotPrices[0]!);
  assert.throws(() => act('buy_spot', { spots: spots + 1 }), code('bad_request'));
  act('craft', { item: 'tomato_sauce', qty: 1 });
  assert.throws(() => act('craft', { item: 'tomato_sauce', qty: 1 }), code('spots_full'));
  for (let i = 1; i < spotPrices.length; i++) act('buy_spot', { spots: spots + i + 1 });
  assert.equal(state().workshop.spots, spots + spotPrices.length);
  assert.throws(() => act('buy_spot', { spots: spots + spotPrices.length + 1 }), code('no_more_spots'));
});

test('special recipes must be bought first, once', () => {
  const { game, id, act, state } = setup();
  const special = Object.keys(recipes).filter((item) => recipes[item]!.price);
  assert.ok(special.length >= 5);
  for (const item of special) for (const [need, qty] of Object.entries(recipes[item]!.needs)) game.addItem(id, need, qty!);
  assert.throws(() => act('craft', { item: 'lumpia', qty: 1 }), code('recipe_locked'));
  act('buy_recipe', { item: 'lumpia' });
  assert.equal(state().coins, 5000 - recipes.lumpia!.price!);
  assert.throws(() => act('buy_recipe', { item: 'lumpia' }), code('already_owned'));
  assert.deepEqual(state().workshop.recipes, ['lumpia']);
  act('craft', { item: 'lumpia', qty: 1 });
  for (const item of ['tomato_sauce', 'constructor', null]) assert.throws(() => act('buy_recipe', { item }), code('unknown_recipe'));
  game.db.exec('UPDATE players SET coins = 1');
  assert.throws(() => act('buy_recipe', { item: 'bibingka' }), code('not_enough_coins'));
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM recipes').get()!.n, 0);
});
