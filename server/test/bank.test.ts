import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const DAY = 86_400_000;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `bank-test-${++n}` });
  const coins = (to: number) => game.db.prepare('UPDATE players SET coins = ?').run(to);
  const bank = () => game.state(id).bank;
  return { clock, game, id, act, coins, bank };
}

test('coins go in and out, and never appear or vanish', () => {
  const { act, coins, bank, game, id } = setup();
  coins(500);
  act('save_coins', { amount: 300 });
  assert.deepEqual([game.state(id).coins, bank().saved], [200, 300]);
  assert.throws(() => act('save_coins', { amount: 201 }), code('not_enough_coins'));
  assert.throws(() => act('take_coins', { amount: 301 }), code('not_enough_saved'));
  assert.deepEqual([game.state(id).coins, bank().saved], [200, 300]);
  act('take_coins', { amount: 300 });
  assert.deepEqual([game.state(id).coins, bank().saved], [500, 0]);
  for (const amount of [0, -5, 1.5, '5', null, NaN, 1e300]) for (const action of ['save_coins', 'take_coins']) assert.throws(() => act(action, { amount }), code('bad_amount'));
});

test('a repeated request moves coins once', () => {
  const { game, id, coins, bank } = setup();
  coins(100);
  for (let i = 0; i < 2; i++) game.act(id, 'save_coins', { amount: 40, requestId: 'bank-same-request' });
  assert.deepEqual([game.state(id).coins, bank().saved], [60, 40]);
});

test('only coins that stay a whole day earn interest', () => {
  const { act, coins, bank, clock } = setup();
  coins(600);
  act('save_coins', { amount: 500 });
  assert.equal(bank().next, 0);
  clock.t = bank().nextAt - 1;
  assert.equal(bank().saved, 500);
  clock.t += 1;
  assert.deepEqual([bank().saved, bank().next], [500, 10]);
  // Taking coins out and putting them back does not count as staying.
  act('take_coins', { amount: 400 });
  act('save_coins', { amount: 400 });
  assert.equal(bank().next, 2);
  clock.t += DAY;
  assert.deepEqual([bank().saved, bank().earned, bank().next], [502, 2, 10]);
  act('take_coins', { amount: 502 });
  clock.t += 3 * DAY;
  assert.deepEqual([bank().saved, bank().earned], [0, 2]);
});

test('interest has a limit for each day and for a long absence', () => {
  const { act, coins, bank, clock } = setup();
  const { mostPerDay, mostDays } = catalog.bank;
  coins(100_000);
  act('save_coins', { amount: 100_000 });
  clock.t += DAY;
  assert.equal(bank().next, mostPerDay);
  clock.t += 100 * DAY;
  // The first of the paid nights only starts the count.
  assert.equal(bank().earned, mostPerDay * (mostDays - 1));
  const { saved } = bank();
  act('take_coins', { amount: 1 });
  assert.equal(bank().saved, saved - 1);
  clock.t += DAY;
  assert.equal(bank().saved, saved - 1 + mostPerDay);
});

test('a full bank account is not being broke, and leaves with its owner', () => {
  const { act, coins, game, id } = setup();
  coins(30);
  game.db.exec('DELETE FROM inventory');
  act('save_coins', { amount: 30 });
  assert.deepEqual(game.state(id).inventory, {});
  assert.equal(game.state(id).coins, 0);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM savings').get()!.n, 0);
});
