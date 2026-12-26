import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const { coats, coatPrice, clothPrice } = catalog.horses;
const HOUR = 3_600_000;

function setup() {
  const clock = { t: Date.parse('2027-02-01T02:00:00Z') };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' } });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `stable-test-${++n}` });
  const horses = () => game.state(id).animals.filter((a) => a.kind === 'horse');
  game.db.exec('UPDATE players SET coins = 50000');
  return { clock, game, id, act, horses, state: () => game.state(id) };
}

test('a grown horse can be ridden, and not together with a vehicle', () => {
  const { clock, game, act, horses, state } = setup();
  act('buy_animal', { kind: 'horse' });
  act('buy_animal', { kind: 'horse' });
  const [one, two] = horses().map((h) => h.id);
  assert.notEqual(horses()[0]!.coat, horses()[1]!.coat);
  assert.equal(state().horse, null);
  assert.throws(() => act('ride', { kind: 'horse', animalId: one }), code('too_young'));
  clock.t += 2 * HOUR;
  const llama = state().animals.find((a) => a.kind === 'llama')!.id;
  for (const animalId of [llama, 999, undefined, 'x', null]) assert.throws(() => act('ride', { kind: 'horse', animalId }), code('unknown_animal'));
  act('buy_vehicle', { kind: 'scooter', color: catalog.vehicles.colors[0] });
  act('ride', { kind: 'horse', animalId: one });
  assert.deepEqual(state().ride, { kind: 'horse', color: `${horses()[0]!.coat} 1` });
  assert.equal(state().horse, one);
  act('ride', { kind: 'horse', animalId: two });
  assert.equal(state().horse, two);
  assert.equal(game.db.prepare('SELECT sum(riding) AS n FROM horses').get()!.n, 1);
  act('ride', { kind: 'scooter' });
  assert.equal(state().ride!.kind, 'scooter');
  assert.equal(state().horse, null);
  act('ride', { kind: 'horse', animalId: one });
  act('ride', { kind: null });
  assert.equal(state().ride, null);
});

test('an ill horse puts its rider down until it is well', () => {
  const { clock, game, id, act, horses, state } = setup();
  act('buy_animal', { kind: 'horse' });
  clock.t += 2 * HOUR;
  const animalId = Number(horses()[0]!.id);
  act('ride', { kind: 'horse', animalId });
  game.sicken(id, animalId);
  assert.equal(state().ride, null);
  assert.throws(() => act('ride', { kind: 'horse', animalId }), code('too_sick_to_ride'));
  clock.t += catalog.vet.restHours * HOUR;
  act('ride', { kind: 'horse', animalId });
  assert.equal(state().horse, animalId);
});

test('grooming costs only what changes, and visitors do not see the horse twice', () => {
  const { clock, game, id, act, horses, state } = setup();
  act('buy_animal', { kind: 'horse' });
  clock.t += 2 * HOUR;
  const { id: animalId, coat } = horses()[0]!;
  const other = coats.find((c) => c.id !== coat)!.id;
  const coins = state().coins;
  assert.throws(() => act('groom', { animalId, coat, cloth: 1 }), code('same_color'));
  act('groom', { animalId, coat, cloth: 3 });
  assert.equal(state().coins, coins - clothPrice);
  act('ride', { kind: 'horse', animalId });
  act('groom', { animalId, coat: other, cloth: 0 });
  assert.equal(state().coins, coins - 2 * clothPrice - coatPrice);
  assert.deepEqual(state().ride, { kind: 'horse', color: `${other} 0` });
  for (const [c, cloth] of [['zebra', 0], [null, 0], [other, 9], [other, -1], [other, 1.5], [other, '1']]) assert.throws(() => act('groom', { animalId, coat: c, cloth }), code('bad_color'));
  assert.throws(() => act('groom', { animalId: 999, coat, cloth: 1 }), code('unknown_animal'));
  assert.equal(game.publicFarm(id, false)!.animals.some((a) => a.kind === 'horse'), false);
  act('ride', { kind: null });
  assert.equal(game.publicFarm(id, false)!.animals.find((a) => a.kind === 'horse')!.coat, other);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM horses').get()!.n, 0);
});
