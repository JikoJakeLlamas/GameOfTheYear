import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const { health } = catalog;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `health-test-${++n}` });
  const tire = () => game.db.prepare('UPDATE players SET energy = 10, energy_at = ?').run(clock.t);
  return { clock, game, id, act, tire };
}

test('the check-up is free once a day and not wasted on the rested', () => {
  const { act, clock, game, id, tire } = setup();
  assert.throws(() => act('checkup'), code('not_hungry'));
  assert.equal(game.state(id).health.checkupAt, 0);
  tire();
  const { coins } = game.state(id);
  assert.equal(act('checkup').result.energy, health.checkup);
  assert.equal(game.state(id).coins, coins);
  assert.throws(() => act('checkup'), code('checked_today'));
  clock.t = game.state(id).health.checkupAt - 1;
  tire();
  assert.throws(() => act('checkup'), code('checked_today'));
  clock.t += 1;
  tire();
  act('checkup');
});

test('vitamins make farm work free for a while, one at a time', () => {
  const { act, clock, game, id, tire } = setup();
  assert.throws(() => act('take_vitamins'), code('not_enough_items'));
  game.db.exec('UPDATE players SET coins = 200');
  act('buy', { item: health.vitamins, qty: 2 });
  tire();
  act('take_vitamins');
  assert.equal(game.state(id).inventory[health.vitamins], 1);
  act('plant', { x: 9, y: 10, crop: 'tomato' });
  assert.equal(game.state(id).energy.amount, 10);
  assert.throws(() => act('take_vitamins'), code('still_strong'));
  assert.equal(game.state(id).inventory[health.vitamins], 1);
  clock.t += health.boostMinutes * 60_000;
  tire();
  act('plant', { x: 10, y: 10, crop: 'tomato' });
  assert.equal(game.state(id).energy.amount, 10 - catalog.energy.costs.plant!);
  act('take_vitamins');
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM health').get()!.n, 0);
});
