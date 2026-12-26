import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const MINUTE = 60_000;

function setup() {
  const clock = { t: Date.parse('2027-02-01T02:00:00Z') };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: {} });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `deliver-test-${++n}` });
  game.db.exec('UPDATE players SET coins = 500000');
  return { clock, game, id, act, state: () => game.state(id) };
}

test('places ask for things a farm can grow, and pay more than the Market', () => {
  const grown = new Set([...Object.values(catalog.crops), ...Object.values(catalog.animals), ...Object.values(catalog.trees)].map((c) => c.produce));
  for (const items of Object.values(catalog.deliveries.places)) for (const item of items) assert.ok(grown.has(item) && catalog.items[item]!.sellPrice, item);
  const { state } = setup();
  assert.deepEqual(state().orders, state().orders);
  assert.equal(state().orders.length, catalog.deliveries.jobs.length);
  for (const { job, item, qty, coins } of state().orders) {
    const { from, to } = catalog.deliveries.jobs[job]!;
    assert.ok(qty >= from && qty <= to && coins > catalog.items[item]!.sellPrice! * qty);
  }
  // Everything can be carried by something.
  assert.ok(Math.max(...Object.values(catalog.vehicles.kinds).map((k) => k.cargo)) >= Math.max(...catalog.deliveries.jobs.map((j) => j.to)));
  assert.ok(catalog.deliveries.onFoot >= catalog.deliveries.jobs[0]!.to);
});

test('an order is paid once, and the next one takes a while', () => {
  const { clock, game, id, act, state } = setup();
  const [order] = state().orders;
  const { job, n, item, qty, coins } = order!;
  assert.throws(() => act('deliver', { job, n }), code('not_enough_items'));
  game.addItem(id, item, qty + 1);
  const had = state().coins;
  act('deliver', { job, n });
  assert.equal(state().coins, had + coins);
  assert.equal(state().inventory[item], 1);
  for (const again of [n, n + 1]) assert.throws(() => act('deliver', { job, n: again }), code('order_gone'));
  assert.throws(() => act('deliver', { job: 9, n: 0 }), code('bad_request'));
  clock.t += catalog.deliveries.waitMinutes * MINUTE;
  assert.throws(() => act('deliver', { job, n }), code('order_gone'));
  assert.ok(state().orders[0]!.readyAt <= clock.t && state().orders[0]!.n === 1);
});

test('big orders need something big to drive', () => {
  const { game, id, act, state } = setup();
  const { job, n, item, qty } = state().orders[2]!;
  game.addItem(id, item, qty);
  assert.throws(() => act('deliver', { job, n }), code('too_much_to_carry'));
  act('buy_vehicle', { kind: 'scooter', color: catalog.vehicles.colors[0] });
  assert.throws(() => act('deliver', { job, n }), code('too_much_to_carry'));
  act('buy_vehicle', { kind: 'jeepney', color: catalog.vehicles.colors[0] });
  act('deliver', { job, n });
  assert.equal(state().inventory[item], undefined);
});

test('an order can be turned down for another, and goes with the account', () => {
  const { clock, game, id, act, state } = setup();
  act('skip_order', { job: 1, n: 0 });
  assert.throws(() => act('skip_order', { job: 1, n: 1 }), code('order_gone'));
  clock.t += catalog.deliveries.skipMinutes * MINUTE;
  act('skip_order', { job: 1, n: 1 });
  assert.equal(state().orders[1]!.n, 2);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM orders').get()!.n, 0);
});
