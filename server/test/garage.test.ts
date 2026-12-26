import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const { kinds, colors, paintPrice } = catalog.vehicles;
const [red, blue] = colors as [string, string];

function setup() {
  const game = oldFarms(new Game(':memory:'));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `garage-test-${++n}` });
  const state = () => game.state(id);
  return { game, id, act, state };
}

test('a vehicle is bought once, ridden at once, and painted', () => {
  const { game, act, state } = setup();
  assert.throws(() => act('buy_vehicle', { kind: 'bicycle', color: red }), code('not_enough_coins'));
  assert.deepEqual(state().vehicles, []);
  game.db.exec('UPDATE players SET coins = 10000');
  act('buy_vehicle', { kind: 'bicycle', color: red });
  assert.equal(state().coins, 10000 - kinds.bicycle!.price);
  assert.deepEqual(state().ride, { kind: 'bicycle', color: red });
  assert.throws(() => act('buy_vehicle', { kind: 'bicycle', color: blue }), code('already_owned'));
  assert.throws(() => act('paint_vehicle', { kind: 'bicycle', color: red }), code('same_color'));
  act('paint_vehicle', { kind: 'bicycle', color: blue });
  assert.deepEqual(state().vehicles, [{ kind: 'bicycle', color: blue }]);
  assert.equal(state().coins, 10000 - kinds.bicycle!.price - paintPrice);
  for (const kind of ['tank', 'constructor', null, 3]) assert.throws(() => act('buy_vehicle', { kind, color: red }), code('unknown_vehicle'));
  for (const color of ['#000000', null]) assert.throws(() => act('buy_vehicle', { kind: 'scooter', color }), code('bad_color'));
});

test('one vehicle at a time, and only your own', () => {
  const { game, id, act, state } = setup();
  game.db.exec('UPDATE players SET coins = 10000');
  for (const kind of ['bicycle', undefined, 3, '']) assert.throws(() => act('ride', { kind }), code('not_owned'));
  assert.throws(() => act('paint_vehicle', { kind: 'bicycle', color: red }), code('not_owned'));
  act('buy_vehicle', { kind: 'scooter', color: red });
  act('buy_vehicle', { kind: 'bicycle', color: blue });
  assert.equal(state().ride!.kind, 'bicycle');
  act('ride', { kind: 'scooter' });
  assert.deepEqual(state().ride, { kind: 'scooter', color: red });
  act('ride', { kind: null });
  assert.equal(state().ride, null);
  assert.equal(state().vehicles.length, 2);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM vehicles').get()!.n, 0);
});
