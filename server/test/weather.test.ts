import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { Weather } from '../src/weather.ts';

const SLOT = catalog.weather.slotMinutes * 60_000;

test('everyone gets the same weather, and the forecast comes true', () => {
  const clock = { t: 1_800_000_000_000 };
  const [a, b] = [new Weather(() => clock.t), new Weather(() => clock.t)];
  const seen: Record<string, number> = {};
  for (let i = 0; i < 2000; i++) {
    const promised = a.forecast();
    assert.deepEqual(promised, b.forecast());
    assert.ok(promised[0]!.from <= clock.t && clock.t < promised[1]!.from);
    clock.t += SLOT;
    assert.deepEqual(a.forecast().slice(0, -1), promised.slice(1));
    seen[promised[0]!.kind] = (seen[promised[0]!.kind] ?? 0) + 1;
  }
  const total = Object.values(catalog.weather.kinds).reduce((sum, k) => sum + k.chance, 0);
  for (const [kind, { chance }] of Object.entries(catalog.weather.kinds))
    assert.ok(Math.abs(seen[kind]! / 2000 - chance / total) < 0.05, `${kind}: ${seen[kind]}`);
});

test('rain makes crops ripe sooner, but only while it falls', () => {
  const clock = { t: 100 * SLOT };
  const weather = new Weather(() => clock.t);
  const { growth } = catalog.weather.kinds.rain!;
  weather.fixed = 'sunny';
  assert.equal(weather.ripeAt(clock.t, 900), clock.t + 900_000);
  weather.fixed = 'rain';
  assert.equal(weather.ripeAt(clock.t, 900), clock.t + 900_000 / growth);
  // Ten dry minutes, then rain for the rest.
  weather.fixed = undefined;
  weather.kindAt = (slot) => (slot === 100 ? 'sunny' : 'rain');
  clock.t = 101 * SLOT - 600_000;
  assert.equal(weather.ripeAt(clock.t, 1200), 101 * SLOT + 600_000 / growth);
  // Rain that is over again leaves the rest at normal speed.
  weather.kindAt = (slot) => (slot === 101 ? 'rain' : 'sunny');
  const watered = SLOT * growth;
  assert.equal(weather.ripeAt(clock.t, (600_000 + watered + 60_000) / 1000), 102 * SLOT + 60_000);
});

test('planting uses the weather, and players see the forecast', () => {
  const clock = { t: 100 * SLOT };
  const game = new Game(':memory:', () => clock.t);
  game.weather.fixed = 'storm';
  const token = 'a'.repeat(64);
  const state = game.register(token, { name: 'Tala', avatar: { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' } });
  assert.equal(state.weather.length, catalog.weather.forecast);
  const { house, field } = catalog.buildings;
  game.act(game.authenticate(token), 'settle', { house: house!.start, field: field!.start, requestId: 'weather-req-0' });
  const planted = game.act(game.authenticate(token), 'plant', { x: 8, y: 11, crop: 'tomato', requestId: 'weather-req-1' });
  assert.equal(planted.state.plantings[0]!.readyAt, clock.t + 300_000 / catalog.weather.kinds.storm!.growth);
});
