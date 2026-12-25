import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const DAY = 86_400_000;
const { kinds, max, finds, tricks } = catalog.pets;

function setup() {
  const clock = { t: Date.UTC(2026, 11, 24, 4) };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  let n = 0;
  const join = (digit: string) => {
    const token = digit.padStart(64, '0');
    game.register(token, { name: `Tala ${digit}`, avatar });
    const id = game.authenticate(token);
    return { id, act: (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `pets-test-${++n}` }), state: () => game.state(id) };
  };
  const me = join('1');
  game.db.exec('UPDATE players SET coins = 5000');
  const pay = (what: 'license' | 'dog' | 'cat', times = 1) => { for (let i = 0; i < times; i++) game.pets.setPaid(me.id, what, true); };
  const cash = (amount: number) => game.wallet.adjust(me.id, amount);
  return { game, clock, join, pay, cash, ...me };
}

test('a pet is adopted with a name and comes along', () => {
  const { act, state, game, pay } = setup();
  assert.deepEqual([kinds.dog!.cash, kinds.cat!.cash, catalog.pets.license.cash], [150, 100, 50]);
  assert.throws(() => act('adopt_pet', { kind: 'dog', coat: 'tan', name: 'Bantay' }), code('not_enough_cash'));
  pay('dog');
  assert.equal(state().petRules.paid.dog, 1);
  assert.throws(() => act('adopt_pet', { kind: 'cat', coat: 'gray', name: 'Muning' }), code('not_enough_cash'));
  act('adopt_pet', { kind: 'dog', coat: 'tan', name: 'Bantay' });
  assert.equal(state().coins, 5000);
  assert.throws(() => act('adopt_pet', { kind: 'dog', coat: 'tan', name: 'Bantay' }), code('not_enough_cash'));
  assert.throws(() => act('adopt_pet', { kind: 'dog', coat: 'husky', name: 'Bantay' }), code('not_enough_cash'));
  pay('cat', max + 1);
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
  assert.equal(state().petRules.paid.cat, 2); // kept for later
});

test('the first cuddle of a day brings friendship and a find', () => {
  const { act, state, clock, game, pay } = setup();
  pay('cat');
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
  const { act, state, game, id, join, pay } = setup();
  pay('dog');
  act('adopt_pet', { kind: 'dog', coat: 'patch', name: 'Bantay' });
  const pet = state().pets[0]!.id;
  const other = join('2');
  for (const action of ['cuddle', 'walk_pet', 'name_pet']) assert.throws(() => other.act(action, { pet, name: 'Mine' }), code('unknown_pet'));
  const farm = game.publicFarm(id, false)!;
  assert.equal(farm.pets.length, 1);
  assert.ok(!JSON.stringify(farm).includes('Bantay'));
  game.pets.setPaid(id, 'license', true);
  assert.deepEqual(Object.keys(game.pets.along(id)!).sort(), ['bornAt', 'coat', 'grownAt', 'kind']);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM pets').get()!.n, 0);
});

test('pets follow or stay, and need a license to be seen in town', () => {
  const { game, id, act, state, pay } = setup();
  pay('dog');
  act('adopt_pet', { kind: 'dog', coat: 'tan', name: 'Buddy' });
  const paid = { dog: 0, cat: 0, llama: 0, bird: 0 };
  assert.deepEqual(state().petRules, { llamaFollows: true, licensed: false, paid });
  assert.equal(game.pets.along(id), null);
  act('walk_llama', { follow: false });
  assert.equal(state().petRules.llamaFollows, false);
  for (const follow of [1, 'yes', null, undefined]) assert.throws(() => act('walk_llama', { follow }), code('bad_request'));
  for (const action of ['license', 'set_license', 'add_cash', 'topup']) assert.throws(() => act(action, { on: true }));
  assert.throws(() => act('buy_license'), code('not_enough_cash'));
  game.pets.setPaid(id, 'license', true);
  assert.deepEqual(state().petRules, { llamaFollows: false, licensed: true, paid });
  assert.equal(game.pets.along(id)!.kind, 'dog');
  act('walk_llama', { follow: true });
  assert.deepEqual(state().petRules, { llamaFollows: true, licensed: true, paid });
  game.pets.setPaid(id, 'license', false);
  assert.equal(game.pets.along(id), null);
});

test('LlamaCash buys premium pets and the license, once and at the right price', () => {
  const { act, state, game, id, cash } = setup();
  cash(2000);
  let left = 2000;
  for (const [kind, coat] of [['llama', 'brown'], ['llama', 'white'], ['dog', 'husky'], ['cat', 'persian'], ['bird', 'owl']] as const) {
    act('adopt_pet', { kind, coat, name: 'Ganda' });
    left -= kinds[kind]!.premium[coat]!;
    assert.equal(state().cash, left);
  }
  act('adopt_pet', { kind: 'dog', coat: 'tan', name: 'Bantay' }); // an ordinary one costs less
  assert.equal(state().cash, left -= kinds.dog!.cash);
  assert.equal(state().coins, 5000);
  // The same request twice is one purchase.
  const again = { kind: 'bird', coat: 'parrot', name: 'Loro', requestId: 'same-request-1' };
  game.act(id, 'adopt_pet', again);
  game.act(id, 'adopt_pet', again);
  assert.equal(state().cash, left -= 200);
  act('buy_license');
  assert.equal(state().cash, left - 50);
  assert.throws(() => act('buy_license'), code('already_owned'));
  for (const { premium, coats, names } of Object.values(kinds)) {
    assert.equal(names.length, Object.keys(coats).length);
    for (const coat of Object.keys(premium)) assert.ok(coats[coat]);
  }
});

test('only a dog leaves the farm', () => {
  const { act, state, game, id, cash } = setup();
  cash(2000);
  act('buy_license');
  for (const [kind, coat] of [['cat', 'siamese'], ['bird', 'cockatoo'], ['llama', 'white']] as const) {
    act('adopt_pet', { kind, coat, name: 'Ganda' });
    assert.equal(state().pets.at(-1)!.along, true);
    assert.equal(game.pets.along(id), null);
  }
  act('adopt_pet', { kind: 'dog', coat: 'corgi', name: 'Bantay' });
  assert.equal(game.pets.along(id)!.coat, 'corgi');
});
