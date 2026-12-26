import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { Weather } from '../src/weather.ts';

const SLOT = catalog.weather.slotMinutes * 60_000;

test('everyone gets the same weather, and the forecast comes true', () => {
  const clock = { t: 1_800_000_000_000 };
  const [a, b] = [new Weather(() => clock.t), new Weather(() => clock.t)];
  for (let i = 0; i < 2000; i++) {
    const promised = a.forecast();
    assert.deepEqual(promised, b.forecast());
    assert.ok(promised[0]!.from <= clock.t && clock.t < promised[1]!.from);
    clock.t += SLOT;
    assert.deepEqual(a.forecast().slice(0, -1), promised.slice(1));
  }
});

test('every week from Monday to Sunday has three rainy days and a storm', () => {
  const day = 86_400_000;
  const monday = Date.UTC(2026, 11, 28) - 8 * 3_600_000; // midnight in the Philippines
  const weather = new Weather(() => monday);
  const orders = new Set<string>();
  const wet = { slots: 0, all: 0 };
  for (let week = 0; week < 60; week++) {
    const days = Array.from({ length: 7 }, (_, i) => weather.dayAt(monday + (week * 7 + i) * day));
    assert.deepEqual([...days].sort(), ['fair', 'fair', 'fair', 'rain', 'rain', 'rain', 'storm']);
    orders.add(days.join());
    for (const [i, kind] of days.entries()) {
      assert.equal(weather.dayAt(monday + (week * 7 + i + 1) * day - 1), kind, 'the same from midnight to midnight');
      const first = (monday + (week * 7 + i) * day) / SLOT;
      const slots = Array.from({ length: day / SLOT }, (_, n) => weather.kindAt(first + n)).filter((s) => s !== 'windy');
      const own = slots.filter((s) => s === kind).length;
      if (kind === 'fair') assert.ok(slots.every((s) => s in catalog.weather.fair));
      else assert.ok(own > slots.length * 0.3 && own < slots.length * 0.9 && slots.every((s) => s === kind || s in catalog.weather.fair), `${kind}: ${own}`);
      wet.slots += slots.filter((s) => s === 'rain' || s === 'storm').length;
      wet.all += day / SLOT;
    }
  }
  assert.ok(orders.size > 30, 'the days come in another order');
  assert.ok(Math.abs(wet.slots / wet.all - (4 / 7) * catalog.weather.share) < 0.03, 'about as much rain for crops as ever');
});

test('it is windy once or twice in every seven days of the game, at random', () => {
  const week = 7 * catalog.weather.dayMinutes * 60_000;
  const [weather, other] = [new Weather(() => 0), new Weather(() => 0)];
  const begin = Math.floor(1_800_000_000_000 / week);
  const counts = new Map<number, number>();
  const when = new Set<number>();
  let last = -2;
  for (let w = begin; w < begin + 400; w++) {
    let windy = 0;
    for (let slot = Math.ceil((w * week) / SLOT); slot * SLOT < (w + 1) * week; slot++) {
      if (weather.kindAt(slot) !== 'windy') continue;
      windy++;
      when.add(slot - Math.ceil((w * week) / SLOT));
      assert.ok(slot > last + 1, 'never one right after the other');
      last = slot;
    }
    counts.set(windy, (counts.get(windy) ?? 0) + 1);
  }
  assert.deepEqual([...counts.keys()].sort(), [1, 2]);
  assert.ok(counts.get(1)! > 120 && counts.get(2)! > 120, 'about as often once as twice');
  assert.ok(when.size > 12, 'at any time of the week');
  // Whoever asks in another order gets the same answer.
  const slots = Array.from({ length: 200 }, (_, i) => Math.floor(1_800_000_000_000 / SLOT) + i);
  assert.deepEqual([...slots].reverse().map((s) => other.kindAt(s)).reverse(), slots.map((s) => weather.kindAt(s)));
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
