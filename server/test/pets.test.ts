import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const DAY = 86_400_000;
const { kinds, max, finds, tricks } = catalog.pets;

function setup() {
  const clock = { t: Date.UTC(2026, 11, 24, 4) };
  const game = new Game(':memory:', () => clock.t);
  let n = 0;
  const join = (digit: string) => {
    const token = digit.padStart(64, '0');
    game.register(token, { name: `Tala ${digit}`, avatar });
    const id = game.authenticate(token);
    return { id, act: (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `pets-test-${++n}` }), state: () => game.state(id) };
  };
  const me = join('1');
  game.db.exec('UPDATE players SET coins = 5000');
  return { game, clock, join, ...me };
}

test('a pet is adopted with a name and comes along', () => {
  const { act, state, game } = setup();
  act('adopt_pet', { kind: 'dog', coat: 'tan', name: 'Bantay' });
  assert.equal(state().coins, 5000 - kinds.dog!.price);
  const [dog] = state().pets;
  assert.deepEqual([dog!.name, dog!.coat, dog!.along, dog!.bond], ['Bantay', 'tan', true, 0]);
  act('adopt_pet', { kind: 'cat', coat: 'gray', name: 'Muning' });
  assert.deepEqual(state().pets.map((p) => p.along), [false, true]);
  act('walk_pet', { pet: dog!.id });
  assert.deepEqual(state().pets.map((p) => p.along), [true, false]);
  act('walk_pet', { pet: null });
  assert.ok(state().pets.every((p) => !p.along));
  act('name_pet', { pet: dog!.id, name: 'Tagpi' });
  assert.equal(state().pets[0]!.name, 'Tagpi');
  for (const bad of [{ kind: 'tiger', coat: 'tan' }, { kind: 'constructor', coat: 'tan' }, { kind: 'dog', coat: 'gray' }, { kind: 'dog', coat: null }])
    assert.throws(() => act('adopt_pet', { ...bad, name: 'Bantay' }), code('unknown_pet'));
  assert.throws(() => act('adopt_pet', { kind: 'dog', coat: 'tan', name: '<b>' }), code('bad_name'));
  while (state().pets.length < max) act('adopt_pet', { kind: 'cat', coat: 'orange', name: 'Kiting' });
  assert.throws(() => act('adopt_pet', { kind: 'cat', coat: 'orange', name: 'Kiting' }), code('too_many_pets'));
  game.db.exec('DELETE FROM pets; UPDATE players SET coins = 1');
  assert.throws(() => act('adopt_pet', { kind: 'dog', coat: 'tan', name: 'Bantay' }), code('not_enough_coins'));
});

test('the first cuddle of a day brings friendship and a find', () => {
  const { act, state, clock, game } = setup();
  act('adopt_pet', { kind: 'cat', coat: 'calico', name: 'Muning' });
  const pet = state().pets[0]!.id;
  game.random = () => 0;
  const [item, qty] = Object.entries(finds)[0]!;
  const had = state().inventory[item] ?? 0;
  const { result } = act('cuddle', { pet });
  assert.deepEqual([result.item, result.qty], [item, qty]);
  assert.equal(state().inventory[item], had + qty);
  assert.throws(() => act('cuddle', { pet }), code('cuddled_today'));
  game.random = () => 0.9999;
  const learned = [result.learned];
  const last = Math.max(...Object.values(tricks));
  for (let day = 2; day <= last; day++) {
    clock.t += DAY;
    learned.push(act('cuddle', { pet }).result.learned);
  }
  assert.equal(state().pets[0]!.bond, last);
  assert.deepEqual(learned.filter(Boolean), Object.keys(tricks));
  for (const other of [pet + 1, '1', null]) assert.throws(() => act('cuddle', { pet: other }), code('unknown_pet'));
});

test('pets belong to one player, and visitors never see their names', () => {
  const { act, state, game, id, join } = setup();
  act('adopt_pet', { kind: 'dog', coat: 'patch', name: 'Bantay' });
  const pet = state().pets[0]!.id;
  const other = join('2');
  for (const action of ['cuddle', 'walk_pet', 'name_pet']) assert.throws(() => other.act(action, { pet, name: 'Mine' }), code('unknown_pet'));
  const farm = game.publicFarm(id, false)!;
  assert.equal(farm.pets.length, 1);
  assert.ok(!JSON.stringify(farm).includes('Bantay'));
  assert.deepEqual(Object.keys(game.pets.along(id)!).sort(), ['bornAt', 'coat', 'grownAt', 'kind']);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM pets').get()!.n, 0);
});
