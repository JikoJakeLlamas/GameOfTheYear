import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { test } from 'node:test';
import { catalog, dealsOf, Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';
import { oldFarms } from './helpers.ts';

const TOKEN = 'a'.repeat(64);
const PROFILE = { name: 'Llama Fan', avatar: { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' } };
const FIVE_MIN = 300_000;
let n = 0;
const rid = () => `request-${++n}`;
const code = (c: string) => ({ code: c });

function setup() {
  const clock = { t: 1_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  game.weather.fixed = 'sunny';
  game.register(TOKEN, PROFILE);
  const id = game.authenticate(TOKEN);
  const act = (action: string, params: object, requestId = rid()) => game.act(id, action, { ...params, requestId });
  return { clock, game, id, act };
}

test('tomato: not ready before five minutes, harvested exactly once after', () => {
  const { clock, act } = setup();
  assert.equal(act('plant', { x: 8, y: 8, crop: 'tomato' }).state.inventory.tomato_seed, 9);
  clock.t += FIVE_MIN - 1;
  assert.throws(() => act('harvest', { x: 8, y: 8 }), code('not_ready'));
  clock.t += 1;
  assert.equal(act('harvest', { x: 8, y: 8 }).state.inventory.tomato, 2);
  assert.throws(() => act('harvest', { x: 8, y: 8 }), code('nothing_planted'));
});

test('a retried request is applied once, and its id cannot be reused for something else', () => {
  const { act } = setup();
  const id = rid();
  act('buy', { item: 'tomato_seed', qty: 3 }, id);
  const again = act('buy', { item: 'tomato_seed', qty: 3 }, id);
  assert.equal(again.state.coins, 14);
  assert.equal(again.state.inventory.tomato_seed, 13);
  assert.throws(() => act('buy', { item: 'tomato_seed', qty: 4 }, id), code('request_id_reused'));
});

test('invalid trades change nothing', () => {
  const { act, game, id } = setup();
  const before = game.state(id);
  assert.throws(() => act('buy', { item: 'tomato_seed', qty: 11 }), code('not_enough_coins'));
  assert.throws(() => act('sell', { item: 'tomato', qty: 1 }), code('not_enough_items'));
  assert.throws(() => act('sell', { item: 'tomato_seed', qty: 1 }), code('not_traded'));
  for (const qty of [0, -5, 1.5, '3', 1000, null]) assert.throws(() => act('buy', { item: 'tomato_seed', qty }), code('bad_quantity'));
  assert.throws(() => act('constructor', {}), code('not_found'));
  assert.deepEqual(game.state(id), before);
});

test('planting respects the plot, buildings and occupied tiles', () => {
  const { act } = setup();
  for (const [x, y] of [[-9, 0], [23, 8], [2, 1], [13, 1], [1.5, 2]])
    assert.throws(() => act('plant', { x, y, crop: 'tomato' }), code('bad_tile'));
  for (const [x, y] of [[-1, 0], [20, 5], [0, 20]]) assert.throws(() => act('plant', { x, y, crop: 'tomato' }), code('not_field'));
  act('plant', { x: 0, y: 0, crop: 'tomato' });
  assert.throws(() => act('plant', { x: 0, y: 0, crop: 'tomato' }), code('tile_occupied'));
});

test('registering twice with one token keeps one player and one starter pack', () => {
  const { act, game } = setup();
  act('buy', { item: 'tomato_seed', qty: 1 });
  assert.equal(game.register(TOKEN, PROFILE).coins, 18);
  assert.throws(() => game.register('short', PROFILE), code('bad_token'));
  assert.throws(() => game.register('b'.repeat(64), { ...PROFILE, name: '<b>' }), code('bad_name'));
});

test('players have separate farms', () => {
  const { act, game } = setup();
  act('plant', { x: 8, y: 8, crop: 'tomato' });
  assert.deepEqual(game.register('b'.repeat(64), PROFILE).plantings, []);
});

test('balance and crops survive a server restart', () => {
  const dir = mkdtempSync(join(tmpdir(), 'llama-'));
  try {
    let game = oldFarms(new Game(join(dir, 't.db'), () => 1));
    game.register(TOKEN, PROFILE);
    game.act(game.authenticate(TOKEN), 'plant', { x: 8, y: 8, crop: 'tomato', requestId: rid() });
    game.act(game.authenticate(TOKEN), 'buy', { item: 'tomato_seed', qty: 1, requestId: rid() });
    game.close();
    game = oldFarms(new Game(join(dir, 't.db'), () => 1 + FIVE_MIN));
    const state = game.act(game.authenticate(TOKEN), 'harvest', { x: 8, y: 8, requestId: rid() }).state;
    assert.equal(state.coins, 18);
    assert.equal(state.inventory.tomato, 2);
    game.close();
  } finally {
    rmSync(dir, { recursive: true });
  }
});

test('every player has one baby llama that grows up in three days, then gives wool', () => {
  const { clock, act, game, id } = setup();
  const DAY = 86_400_000;
  const [llama, ...others] = game.state(id).animals;
  assert.equal(llama.kind, 'llama');
  assert.equal(others.length, 0);
  assert.equal(Number(llama.grownAt) - Number(llama.bornAt), 3 * DAY);
  assert.throws(() => act('buy_animal', { kind: 'llama' }), code('not_traded'));
  act('buy', { item: 'feed', qty: 5 });
  clock.t += 3 * DAY - 1;
  assert.throws(() => act('feed', { kind: 'llama' }), code('nobody_hungry'));
  clock.t += 1;
  assert.equal(act('feed', { kind: 'llama' }).state.inventory.feed, 3);
  assert.throws(() => act('feed', { kind: 'llama' }), code('nobody_hungry'));
  assert.throws(() => act('collect', { kind: 'llama' }), code('nothing_to_collect'));
  clock.t += 4 * 3600_000;
  assert.equal(act('collect', { kind: 'llama' }).state.inventory.wool, 1);
  assert.throws(() => act('collect', { kind: 'llama' }), code('nothing_to_collect'));
});

test('animals: buying, partial feeding, pen limit and names', () => {
  const { clock, act, game, id } = setup();
  assert.throws(() => act('buy_animal', { kind: 'chicken' }), code('not_enough_coins'));
  assert.throws(() => act('buy_animal', { kind: 'toString' }), code('unknown_animal'));
  // Earn money the honest way: tomatoes until there is enough for a full pen.
  while (game.state(id).coins < 8 * catalog.animals.chicken!.buyPrice! + 20) {
    const seeds = Math.min(game.state(id).inventory.tomato_seed ?? 0, 20);
    for (let x = 0; x < seeds; x++) act('plant', { x, y: 10, crop: 'tomato' });
    clock.t += FIVE_MIN;
    for (let x = 0; x < seeds; x++) act('harvest', { x, y: 10 });
    act('sell', { item: 'tomato', qty: seeds * 2 });
    act('buy', { item: 'tomato_seed', qty: 20 });
  }
  for (let i = 0; i < 8; i++) act('buy_animal', { kind: 'chicken' });
  assert.throws(() => act('buy_animal', { kind: 'chicken' }), code('pen_full'));
  clock.t += 600_000;
  assert.throws(() => act('feed', { kind: 'chicken' }), code('not_enough_feed'));
  act('buy', { item: 'feed', qty: 3 });
  assert.deepEqual(act('feed', { kind: 'chicken' }).result, { kind: 'chicken', fed: 3, help: 0, quests: [] });
  clock.t += 600_000;
  const done = act('collect', { kind: 'chicken' });
  assert.equal(done.state.inventory.egg, 3);
  const llama = done.state.animals[0];
  assert.equal(act('rename', { animalId: llama.id, name: ' Bituin ' }).state.animals[0].name, 'Bituin');
  assert.throws(() => act('rename', { animalId: llama.id, name: '<b>' }), code('bad_name'));
  game.register('b'.repeat(64), PROFILE);
  const other = game.authenticate('b'.repeat(64));
  assert.throws(() => game.act(other, 'rename', { animalId: llama.id, name: 'Mine', requestId: rid() }), code('unknown_animal'));
});

test('a player who cannot earn any more gets seeds, once', () => {
  const { clock, act, game } = setup();
  act('buy', { item: 'feed', qty: 10 });
  for (let x = 0; x < 10; x++) assert.equal((act('plant', { x, y: 10, crop: 'tomato' }).result as { help: number }).help, 0);
  clock.t += FIVE_MIN;
  for (let x = 0; x < 10; x++) act('harvest', { x, y: 10 });
  // Quest rewards: 5 coins for planting, 5 seeds for harvesting, 10 coins for selling.
  const rich = act('sell', { item: 'tomato', qty: 20 });
  assert.equal(rich.state.coins, 75);
  game.db.exec("UPDATE players SET coins = 2; UPDATE inventory SET qty = 0 WHERE item = 'tomato_seed'");
  const broke = act('buy', { item: 'feed', qty: 1 });
  assert.equal(broke.state.coins, 0);
  assert.equal(broke.state.inventory.tomato_seed, 5);
  const next = act('rename', { animalId: broke.state.animals[0].id, name: 'Bituin' });
  assert.equal(next.state.inventory.tomato_seed, 5);
});

test('decor: bought when placed, kept in the bag when removed, never on a crop', () => {
  const { act, game, id } = setup();
  const fence = act('place_decor', { kind: 'fence', x: 5, y: 9 });
  assert.equal(fence.state.coins, 17);
  assert.deepEqual(fence.state.decor, [{ x: 5, y: 9, kind: 'fence' }]);
  assert.throws(() => act('place_decor', { kind: 'path', x: 5, y: 9 }), code('tile_occupied'));
  assert.throws(() => act('plant', { x: 5, y: 9, crop: 'tomato' }), code('tile_occupied'));
  act('plant', { x: 6, y: 9, crop: 'tomato' });
  assert.throws(() => act('place_decor', { kind: 'path', x: 6, y: 9 }), code('tile_occupied'));
  assert.throws(() => act('place_decor', { kind: 'path', x: 2, y: 1 }), code('bad_tile'));
  for (const kind of ['tomato', 'constructor', null]) assert.throws(() => act('place_decor', { kind, x: 7, y: 9 }), code('unknown_decor'));
  assert.throws(() => act('place_decor', { kind: 'birdbath', x: 7, y: 9 }), code('not_enough_coins'));
  assert.equal(act('remove_decor', { x: 5, y: 9 }).state.inventory.fence, 1);
  assert.throws(() => act('remove_decor', { x: 5, y: 9 }), code('nothing_here'));
  assert.throws(() => act('sell', { item: 'fence', qty: 1 }), code('not_traded'));
  const moved = act('place_decor', { kind: 'fence', x: 8, y: 9 });
  assert.equal(moved.state.coins, 17);
  assert.equal(moved.state.inventory.fence, undefined);
  game.register('b'.repeat(64), PROFILE);
  const other = game.authenticate('b'.repeat(64));
  assert.throws(() => game.act(other, 'remove_decor', { x: 8, y: 9, requestId: rid() }), code('nothing_here'));
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM decor').get()!.n, 0);
});

test('crafting uses ingredients, takes time and gives everything finished at once', () => {
  const { clock, act, game, id } = setup();
  const give = (item: string, qty: number) => game.db.prepare('INSERT OR REPLACE INTO inventory VALUES (?, ?, ?)').run(id, item, qty);
  assert.throws(() => act('craft', { item: 'cornbread', qty: 1 }), code('not_enough_items'));
  give('corn', 20);
  give('egg', 3);
  // The corn is there but the eggs are not: nothing may be taken.
  assert.throws(() => act('craft', { item: 'cornbread', qty: 5 }), code('not_enough_items'));
  assert.equal(game.state(id).inventory.corn, 20);
  for (const qty of [0, -1, 1.5, 6, '1', null]) assert.throws(() => act('craft', { item: 'cornbread', qty }), code('bad_quantity'));
  for (const item of ['corn', 'constructor', null]) assert.throws(() => act('craft', { item, qty: 1 }), code('unknown_recipe'));

  const request = rid();
  act('craft', { item: 'cornbread', qty: 2 }, request);
  const { state } = act('craft', { item: 'cornbread', qty: 2 }, request);
  assert.deepEqual([state.inventory.corn, state.inventory.egg, state.crafts.length], [12, 1, 1]);
  give('tomato', 12);
  act('craft', { item: 'cornbread', qty: 1 });
  act('craft', { item: 'tomato_sauce', qty: 2 });
  assert.throws(() => act('craft', { item: 'tomato_sauce', qty: 1 }), code('spots_full'));
  assert.throws(() => act('take_crafts', {}), code('nothing_to_collect'));
  clock.t += FIVE_MIN;
  assert.deepEqual((act('take_crafts', {}).result as { items: object }).items, { tomato_sauce: 2 });
  clock.t += FIVE_MIN;
  const last = act('take_crafts', {});
  assert.deepEqual((last.result as { items: object }).items, { cornbread: 3 });
  assert.equal(last.state.inventory.cornbread, 3);
  assert.deepEqual(last.state.crafts, []);
  assert.equal(act('sell', { item: 'cornbread', qty: 3 }).state.coins, last.state.coins + 135);

  act('craft', { item: 'tomato_sauce', qty: 1 });
  assert.ok(!('crafts' in game.publicFarm(id, true)!));
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM crafts').get()!.n, 0);
});

test('no help is given while something is being made', () => {
  const { act, game, id } = setup();
  game.db.exec("UPDATE players SET coins = 0; DELETE FROM inventory; INSERT INTO inventory SELECT id, 'tomato', 4 FROM players");
  const { result, state } = act('craft', { item: 'tomato_sauce', qty: 1 });
  assert.equal(state.coins, 0);
  assert.equal((result as { help: number }).help, 0);
  assert.equal(game.state(id).inventory.tomato_seed, undefined);
});

test('work uses energy, and rest and food bring it back', () => {
  const { clock, act, game, id } = setup();
  const energy = () => game.state(id).energy.amount;
  const { max, restSeconds } = catalog.energy;
  const rest = restSeconds * 1000;
  assert.equal(energy(), max);
  assert.throws(() => act('eat_out', { item: 'coffee' }), code('not_hungry'));
  assert.equal(game.state(id).coins, 20);
  const request = rid();
  act('plant', { x: 8, y: 8, crop: 'tomato' }, request);
  act('plant', { x: 8, y: 8, crop: 'tomato' }, request);
  assert.equal(energy(), max - 1);
  assert.throws(() => act('plant', { x: 8, y: 8, crop: 'tomato' }), code('tile_occupied'));
  act('buy', { item: 'feed', qty: 1 });
  assert.equal(energy(), max - 1);
  // Working now and then does not throw away the rest in between.
  clock.t += rest * 0.6;
  act('plant', { x: 9, y: 8, crop: 'tomato' });
  assert.equal(energy(), max - 2);
  clock.t += rest * 0.4;
  assert.equal(energy(), max - 1);
  clock.t += rest * 50;
  assert.equal(energy(), max);

  // Nothing is refused without energy.
  game.db.prepare('UPDATE players SET energy = 0, energy_at = ?').run(clock.t);
  act('harvest', { x: 8, y: 8 });
  assert.equal(energy(), 0);
  assert.deepEqual((act('eat', { item: 'tomato' }).result as { energy: number }).energy, 4);
  assert.equal(game.state(id).inventory.tomato, 1);
  const { result, state } = act('eat_out', { item: 'coffee' });
  assert.equal((result as { energy: number }).energy, 15);
  assert.equal(state.coins, 20 - 2 - 8);
  assert.throws(() => act('eat_out', { item: 'sinigang' }), code('not_enough_coins'));
  assert.throws(() => act('eat', { item: 'salad' }), code('not_enough_items'));
  for (const item of ['feed', 'coffee', 'constructor', null]) assert.throws(() => act('eat', { item }), code('not_food'));
  for (const item of ['salad', 'constructor', null]) assert.throws(() => act('eat_out', { item }), code('not_food'));
  // Food never fills past the top.
  game.db.prepare('UPDATE players SET energy = 98, energy_at = ?').run(clock.t);
  assert.deepEqual((act('eat', { item: 'tomato' }).result as { energy: number }).energy, 2);
  assert.ok(!('energy' in game.publicFarm(id, true)!));
  for (const item of Object.keys(catalog.energy.food)) assert.ok(catalog.items[item], item);
});

test('fishing: bait, the right moment, and one fish per cast', () => {
  const { clock, act, game, id } = setup();
  const { windowSeconds, graceSeconds } = catalog.fishing;
  assert.throws(() => act('cast', {}), code('not_enough_items'));
  act('buy', { item: 'bait', qty: 5 });
  assert.throws(() => act('reel', {}), code('got_away'));
  game.random = () => 0;
  const cast = act('cast', {});
  assert.deepEqual([cast.state.inventory.bait, cast.state.energy.amount], [4, 98]);
  // The answer must not give the fish away.
  assert.deepEqual(Object.keys(cast.result).sort(), ['help', 'quests', 'waitMs', 'windowMs']);
  const { waitMs } = cast.result as unknown as { waitMs: number };
  clock.t += waitMs - 1;
  assert.throws(() => act('reel', {}), code('got_away'));
  clock.t += 1;
  const request = rid();
  act('reel', {}, request);
  assert.equal(act('reel', {}, request).state.inventory.tilapia, 1);
  assert.throws(() => act('reel', {}), code('got_away'));
  act('cast', {});
  clock.t += waitMs + (windowSeconds + graceSeconds) * 1000 + 1;
  assert.throws(() => act('reel', {}), code('got_away'));
  act('cast', {});
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM casts').get()!.n, 0);
});

test('fishing: what bites depends on the time and the weather', () => {
  const { clock, game } = setup();
  const day = catalog.weather.dayMinutes * 60_000;
  const bites = (hour: number, weather: string) => {
    clock.t = 1000 * day + (hour / 24) * day;
    game.weather.fixed = weather;
    const seen = new Set<string>();
    for (let i = 0; i < 1000; i++) {
      game.random = () => i / 1000;
      seen.add(game['whatBites']());
    }
    return [...seen].sort();
  };
  assert.deepEqual(bites(12, 'sunny'), ['bangus', 'golden_fish', 'tilapia']);
  assert.deepEqual(bites(23, 'cloudy'), ['golden_fish', 'hito', 'tilapia']);
  assert.deepEqual(bites(12, 'storm'), ['bangus', 'golden_fish', 'hipon', 'tilapia']);
  for (const item of Object.keys(catalog.fishing.fish)) assert.ok(catalog.items[item].sellPrice, item);
});

test('fruit trees grow once, then give fruit again and again', () => {
  const { clock, act, game, id } = setup();
  const { growSeconds, regrowSeconds } = catalog.trees.calamansi;
  const at = { x: 8, y: 9 };
  assert.throws(() => act('plant_tree', { ...at, kind: 'calamansi' }), code('not_enough_items'));
  game.db.exec('UPDATE players SET coins = 5000');
  act('buy', { item: 'calamansi_sapling', qty: 20 });
  for (const kind of ['oak', 'constructor', null]) assert.throws(() => act('plant_tree', { ...at, kind }), code('unknown_tree'));
  assert.throws(() => act('plant_tree', { x: 2, y: 1, kind: 'calamansi' }), code('bad_tile'));
  act('plant_tree', { ...at, kind: 'calamansi' });
  // Nothing else fits on that tile, and a tree does not fit on other things.
  assert.throws(() => act('plant', { ...at, crop: 'tomato' }), code('tile_occupied'));
  assert.throws(() => act('place_decor', { ...at, kind: 'fence' }), code('tile_occupied'));
  act('plant', { x: 9, y: 9, crop: 'tomato' });
  assert.throws(() => act('plant_tree', { x: 9, y: 9, kind: 'calamansi' }), code('tile_occupied'));

  clock.t += growSeconds * 1000 - 1;
  assert.throws(() => act('pick', at), code('not_ready'));
  clock.t += 1;
  const request = rid();
  act('pick', at, request);
  assert.equal(act('pick', at, request).state.inventory.calamansi, 5);
  assert.throws(() => act('pick', at), code('not_ready'));
  // Waiting longer does not pile up fruit.
  clock.t += regrowSeconds * 5000;
  assert.equal(act('pick', at).state.inventory.calamansi, 10);
  assert.throws(() => act('pick', at), code('not_ready'));
  assert.throws(() => act('pick', { x: 1, y: 9 }), code('nothing_here'));

  assert.equal(act('remove_tree', at).state.inventory.calamansi_sapling, 20);
  assert.throws(() => act('remove_tree', at), code('nothing_here'));
  for (let i = 0; i < catalog.land[0].trees; i++) act('plant_tree', { x: i, y: 12, kind: 'calamansi' });
  assert.throws(() => act('plant_tree', { x: 15, y: 12, kind: 'calamansi' }), code('too_many_trees'));
  assert.equal(game.publicFarm(id, true)!.trees.length, catalog.land[0].trees);
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM trees').get()!.n, 0);
});

test('more land gives room to the south, one step at a time', () => {
  const { act, game, id } = setup();
  const beyond = { x: 5, y: 21 };
  assert.equal(game.state(id).land, 1);
  assert.throws(() => act('plant', { ...beyond, crop: 'tomato' }), code('not_field'));
  assert.throws(() => act('expand_land', { land: 2 }), code('not_enough_coins'));
  game.db.prepare('UPDATE players SET coins = ?').run(catalog.land.reduce((sum, l) => sum + l.price, 0));
  for (const land of [1, 3, '2', null]) assert.throws(() => act('expand_land', { land }), code('bad_request'));
  const request = rid();
  act('expand_land', { land: 2 }, request);
  const again = act('expand_land', { land: 2 }, request);
  assert.equal(again.state.land, 2);
  assert.throws(() => act('expand_land', { land: 2 }), code('bad_request'));
  assert.throws(() => act('plant', { ...beyond, crop: 'tomato' }), code('not_field'));
  act('lay_ground', { kind: 'soil', tiles: [[beyond.x, beyond.y]] });
  act('plant', { ...beyond, crop: 'tomato' });
  for (let land = 3; land <= catalog.land.length; land++) act('expand_land', { land });
  assert.equal(game.state(id).coins, 0);
  assert.throws(() => act('expand_land', { land: catalog.land.length + 1 }), code('no_more_land'));
  assert.equal(game.publicFarm(id, true)!.land, catalog.land.length);
  // Each step gives more room than the last, for a higher price.
  for (const [i, l] of catalog.land.entries()) {
    const before = catalog.land[i - 1];
    if (before) assert.ok(l.soil > before.soil && l.paths > before.paths && l.price > before.price && l.trees >= before.trees);
  }
});

test('every crop and animal earns something, and waiting longer earns more each time', () => {
  const { items, crops, animals } = catalog;
  const gains = Object.values(crops).map((c) => ({ seconds: c.growSeconds, gain: items[c.produce].sellPrice! * c.yield - items[c.seed].buyPrice! }));
  const keep = Object.values(animals).filter((a) => a.buyPrice).map((a) => ({ seconds: a.produceSeconds, gain: items[a.produce].sellPrice! - items.feed.buyPrice! * a.feed }));
  for (const list of [gains, keep]) {
    list.sort((a, b) => a.seconds - b.seconds);
    list.forEach((one, i) => assert.ok(one.gain > (list[i - 1]?.gain ?? 0), JSON.stringify(one)));
  }
});

test('new crops and animals: rice, duck, goat and pig', () => {
  const { act, game, id, clock } = setup();
  game.db.exec('UPDATE players SET coins = 20000');
  act('buy', { item: 'rice_seed', qty: 1 });
  act('plant', { x: 3, y: 8, crop: 'rice' });
  assert.throws(() => act('harvest', { x: 3, y: 8 }), code('not_ready'));
  act('buy', { item: 'feed', qty: 10 });
  for (const kind of ['duck', 'goat', 'pig']) act('buy_animal', { kind });
  clock.t += 3_600_000;
  assert.equal(act('harvest', { x: 3, y: 8 }).state.inventory.rice, 6);
  for (const kind of ['duck', 'goat', 'pig']) act('feed', { kind });
  assert.equal(game.state(id).inventory.feed, undefined);
  clock.t += 3_600_000;
  for (const [kind, item] of [['duck', 'duck_egg'], ['goat', 'goat_milk'], ['pig', 'truffle']]) assert.equal(act('collect', { kind }).state.inventory[item!], 1);
  assert.equal(act('sell', { item: 'truffle', qty: 1 }).result.coins, 64);
});

test('the newest crops and animals: kalabasa, sheep, rabbit and horse', () => {
  const { act, game, clock } = setup();
  game.db.exec('UPDATE players SET coins = 50000');
  const crops = ['onion', 'potato', 'wheat', 'sunflower', 'kalabasa'];
  crops.forEach((crop, x) => {
    act('buy', { item: `${crop}_seed`, qty: 1 });
    act('plant', { x, y: 8, crop });
  });
  act('buy', { item: 'feed', qty: 13 });
  for (const kind of ['sheep', 'bunny', 'horse']) act('buy_animal', { kind });
  for (let i = 0; i < 3; i++) act('buy_animal', { kind: 'sheep' });
  assert.throws(() => act('buy_animal', { kind: 'sheep' }), code('pen_full'));
  clock.t += 5 * 3_600_000;
  assert.throws(() => act('harvest', { x: 4, y: 8 }), code('not_ready'));
  clock.t += 3_600_000;
  crops.forEach((crop, x) => assert.equal(act('harvest', { x, y: 8 }).state.inventory[crop], catalog.crops[crop]!.yield));
  for (const kind of ['horse', 'bunny', 'sheep']) act('feed', { kind });
  clock.t += 7_200_000;
  for (const [kind, item] of [['sheep', 'wool'], ['bunny', 'angora'], ['horse', 'horseshoe']]) assert.equal(act('collect', { kind }).state.inventory[item!], 1);
  // Something that takes six hours to grow can still be cooked into something better.
  act('buy_recipe', { item: 'kalabasa_pie' });
  assert.ok(catalog.items.kalabasa_pie!.sellPrice! > catalog.items.kalabasa!.sellPrice! + 2 * catalog.items.wheat!.sellPrice! + 2 * catalog.items.egg!.sellPrice!);
});

test('sick animals: never for newcomers or the llama, one at a time, and three ways to get well', () => {
  const { act, game, id, clock } = setup();
  const HOUR = 3_600_000;
  game.random = () => 0;
  game.db.exec('UPDATE players SET coins = 50000');
  act('buy', { item: 'feed', qty: 200 });
  for (const kind of ['chicken', 'chicken', 'cow']) act('buy_animal', { kind });
  const round = (kind: string) => {
    clock.t += HOUR;
    act('feed', { kind });
    clock.t += HOUR;
    return act('collect', { kind });
  };
  const sick = () => game.state(id).animals.filter((a) => a.sickUntil !== null).map((a) => a.kind);
  round('chicken');
  assert.deepEqual(sick(), [], 'newcomers are left in peace');
  const done = game.db.prepare('INSERT INTO quest_progress (player_id, day, quest, amount, done) VALUES (?, 0, ?, 1, 1) ON CONFLICT DO UPDATE SET done = 1');
  for (const quest of catalog.quests.guide) done.run(id, quest.id);
  assert.throws(() => act('heal', { kind: 'chicken' }), code('nobody_sick'));
  assert.throws(() => act('vet_visit', {}), code('nobody_sick'));

  const DAY_THERE = catalog.weather.dayMinutes * 60_000;
  const nextWeek = () => (clock.t = Math.ceil(clock.t / (7 * DAY_THERE)) * 7 * DAY_THERE);
  nextWeek();
  const first = round('chicken');
  assert.deepEqual([first.result.qty, first.result.sick, sick()], [2, true, ['chicken']], 'what it gave is not lost, and only one falls ill');
  act('feed', { kind: 'cow' });
  assert.equal(act('feed', { kind: 'chicken' }).result.fed, 1, 'the healthy one still eats');
  assert.throws(() => act('feed', { kind: 'chicken' }), code('too_sick_to_eat'));
  clock.t += HOUR;
  assert.equal(act('collect', { kind: 'cow' }).result.sick, false, 'not so soon after the last one');
  assert.throws(() => act('heal', { kind: 'chicken' }), code('not_enough_items'));
  act('buy', { item: 'medicine', qty: 1 });
  assert.throws(() => act('heal', { kind: 'cow' }), code('nobody_sick'));
  const healed = act('heal', { kind: 'chicken' });
  assert.deepEqual([sick(), healed.state.inventory.medicine], [[], undefined]);

  act('collect', { kind: 'chicken' });
  clock.t += catalog.vet.gapDays * DAY_THERE;
  assert.equal(round('cow').result.sick, true);
  const before = game.state(id).coins;
  assert.equal(act('vet_visit', {}).state.coins, before - catalog.vet.visitPrice);
  assert.deepEqual(sick(), []);

  nextWeek();
  assert.equal(round('cow').result.sick, true);
  clock.t += catalog.vet.restHours * HOUR - 1;
  assert.deepEqual(sick(), ['cow']);
  clock.t += 1;
  assert.deepEqual(sick(), [], 'it gets well by itself');
  clock.t += 72 * HOUR;
  act('feed', { kind: 'llama' });
  clock.t += 4 * HOUR;
  assert.equal(act('collect', { kind: 'llama' }).result.sick, false);
  round('cow');
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM sick_animals').get()!.n, 0);
});

test('at most two or three animals feel ill in a week of the game', () => {
  const { act, game, id, clock } = setup();
  game.random = () => 0; // as unlucky as can be
  game.db.exec('UPDATE players SET coins = 50000');
  for (let i = 0; i < 4; i++) act('buy', { item: 'feed', qty: 900 });
  for (let i = 0; i < 8; i++) act('buy_animal', { kind: 'chicken' });
  const done = game.db.prepare('INSERT INTO quest_progress (player_id, day, quest, amount, done) VALUES (?, 0, ?, 1, 1) ON CONFLICT DO UPDATE SET done = 1');
  for (const quest of catalog.quests.guide) done.run(id, quest.id);
  const week = 7 * catalog.weather.dayMinutes * 60_000;
  clock.t = Math.ceil((clock.t + catalog.animals.chicken!.growSeconds * 1000) / week) * week;
  const weeks: number[] = [];
  for (let i = 0; i < 9; i++) {
    const end = clock.t + week;
    const ill: number[] = [];
    while (clock.t < end - 900_000) {
      act('feed', { kind: 'chicken' });
      clock.t += 900_000;
      if (act('collect', { kind: 'chicken' }).result.sick) {
        ill.push(Number(game.state(id).animals.find((a) => a.sickUntil !== null)!.id));
        act('vet_visit', {});
      }
    }
    clock.t = end;
    assert.equal(new Set(ill).size, ill.length, 'none of them twice');
    weeks.push(ill.length);
  }
  assert.deepEqual([...new Set(weeks)].sort(), [2, 3], String(weeks));
});

test('everything made is worth more than what goes in', () => {
  for (const [item, { needs }] of Object.entries(catalog.craft.recipes)) {
    const cost = Object.entries(needs).reduce((sum, [need, qty]) => sum + catalog.items[need].sellPrice! * qty!, 0);
    assert.ok(catalog.items[item].sellPrice! > cost, item);
  }
});

test('painting the house costs coins only when a color changes', () => {
  const { act, game, id } = setup();
  const { roof, walls } = game.state(id).house;
  assert.throws(() => act('paint_house', { roof, walls }), code('same_color'));
  assert.throws(() => act('paint_house', { roof: '#4a6d9c', walls }), code('not_enough_coins'));
  game.db.exec('UPDATE players SET coins = 50');
  assert.throws(() => act('paint_house', { roof: '#000000', walls }), code('bad_color'));
  const { state } = act('paint_house', { roof: '#4a6d9c', walls });
  assert.equal(state.coins, 20);
  assert.deepEqual([state.house.roof, state.house.walls], ['#4a6d9c', walls]);
});

test('players from before the llama gift get exactly one at start-up', () => {
  const dir = mkdtempSync(join(tmpdir(), 'llama-'));
  try {
    const file = join(dir, 't.db');
    let game = oldFarms(new Game(file, () => 1));
    game.register(TOKEN, PROFILE);
    game.close();
    const db = new DatabaseSync(file);
    db.exec('DELETE FROM animals');
    db.close();
    for (let i = 0; i < 2; i++) {
      game = oldFarms(new Game(file, () => 5000 + i));
      const { animals } = game.state(game.authenticate(TOKEN));
      assert.deepEqual(animals.map((a) => [a.kind, a.bornAt]), [['llama', 5000]]);
      game.close();
    }
  } finally {
    rmSync(dir, { recursive: true });
  }
});

test('http: auth, bad input and rate limit', async () => {
  const server = createApp(new Game(':memory:')).listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  const base = `http://127.0.0.1:${(server.address() as AddressInfo).port}/v1`;
  try {
    assert.equal((await fetch(`${base}/state`)).status, 401);
    const headers = { authorization: `Bearer ${TOKEN}` };
    assert.equal((await fetch(`${base}/register`, { method: 'POST', headers, body: '{oops' })).status, 400);
    assert.equal((await fetch(`${base}/register`, { method: 'POST', headers, body: 'x'.repeat(9000) })).status, 413);
    assert.equal((await fetch(`${base}/register`, { method: 'POST', headers, body: JSON.stringify(PROFILE) })).status, 200);
    assert.equal((await fetch(`${base}/state`, { headers })).status, 200);
    const many = await Promise.all(Array.from({ length: 80 }, () => fetch(`${base}/catalog`).then((r) => r.status)));
    assert.ok(many.includes(429));
  } finally {
    server.closeAllConnections();
    server.close();
  }
});

test('a player can change their look, but only to what is offered', () => {
  const { game, id, act } = setup();
  const before = game.state(id);
  assert.equal(before.avatar.outfit, 'overalls'); // left out when registering
  const look = { ...before.avatar, body: 'woman', style: 'bob', outfit: 'jeans', hat: 'straw' };
  assert.deepEqual(act('dress', { avatar: look }).state.avatar, look);
  assert.equal(game.state(id).coins, before.coins); // all of that is free
  for (const avatar of [undefined, 'x', { ...look, hat: 'crown' }, { ...look, skin: 5 }, { ...look, shirt: null }]) {
    assert.throws(() => act('dress', { avatar }), code('bad_avatar'));
  }
  act('dress', { avatar: { ...look, wings: 'gold' } });
  assert.deepEqual(game.state(id).avatar, look);
});

test('the face and build of an adventurer can be chosen, and older looks still work', () => {
  const { game, id, act } = setup();
  const parts = ['nose', 'eye_shape', 'brows', 'chin', 'face', 'ears', 'build', 'hairdo'];
  const before = game.state(id);
  for (const part of parts) {
    assert.equal(before.avatar[part], '1'); // left out when registering
    assert.deepEqual(catalog.avatar[part], ['1', '2', '3', '4', '5']);
    for (const bad of ['0', '6', '', 2, null]) assert.throws(() => act('dress', { avatar: { ...before.avatar, [part]: bad } }), code('bad_avatar'));
  }
  const look = { ...before.avatar, outfit: 'adventurer', ...Object.fromEntries(parts.map((part, i) => [part, String((i % 4) + 2)])) };
  assert.deepEqual(act('dress', { avatar: look }).state.avatar, look);
  assert.equal(game.state(id).coins, before.coins); // all of it is free
  // A look saved before there were adventurers keeps its overalls.
  game.db.prepare('UPDATE players SET avatar = ? WHERE id = ?').run(JSON.stringify(PROFILE.avatar), id);
  const old = game.state(id).avatar;
  assert.equal(old.outfit, 'overalls');
  assert.ok(parts.every((part) => old[part] === '1'));
  // Someone new may begin as one.
  const made = game.register('c'.repeat(64), { name: 'Newcomer', avatar: { ...PROFILE.avatar, outfit: 'adventurer', hairdo: '4' } });
  assert.ok(made);
});

test('men and women have their own hairstyles, free and premium', () => {
  const { game, id, act } = setup();
  const { man, woman } = catalog.hairstyles as { man: string[]; woman: string[] };
  assert.deepEqual([...new Set([...man, ...woman])].toSorted(), catalog.avatar.style!.toSorted());
  for (const styles of [man, woman]) {
    const paid = styles.filter((style) => catalog.wardrobePrices.style![style]);
    assert.ok(paid.length >= 5 && styles.length - paid.length >= 3);
    assert.ok(!catalog.wardrobePrices.style![styles[0]!]);
  }
  assert.deepEqual(man.filter((style) => woman.includes(style)), ['none']);
  const before = game.state(id).avatar;
  assert.throws(() => act('dress', { avatar: { ...before, style: 'bob' } }), code('bad_avatar'));
  assert.throws(() => act('dress', { avatar: { ...before, body: 'woman' } }), code('bad_avatar')); // still a man's hair
  const { style: _, ...rest } = before;
  assert.equal(act('dress', { avatar: { ...rest, body: 'woman' } }).state.avatar.style, 'ponytail');
  // Hair from before there were two lists may stay.
  game.db.prepare('UPDATE players SET avatar = ? WHERE id = ?').run(JSON.stringify({ ...before, style: 'bob' }), id);
  assert.equal(act('dress', { avatar: { ...before, style: 'bob', outfit: 'jeans' } }).state.avatar.style, 'bob');
  assert.throws(() => act('dress', { avatar: { ...before, style: 'pixie' } }), code('bad_avatar'));
});

test('the Clothing Shop only has things to wear', () => {
  for (let day = 0; day < 60; day++) {
    assert.deepEqual(Object.keys(dealsOf(day)).map((deal) => deal.split(':')[0]), ['hat', 'extra']);
    for (const deal of Object.keys(dealsOf(day, 'overalls'))) assert.ok(['outfit', 'print', 'shoes', 'hat', 'extra'].includes(deal.split(':')[0]!), deal);
  }
});

test('clothes, shoes, hair and make-up are paid once and then stay in the wardrobe', () => {
  const { game, id, act } = setup();
  const plain = game.state(id).avatar;
  const look = { ...plain, outfit: 'dress', shoes: 'flats', lips: '#c8324a' };
  assert.throws(() => act('dress', { avatar: look }), code('not_enough_coins'));
  assert.deepEqual(game.state(id).avatar, plain);
  assert.deepEqual(game.state(id).wardrobe, []);
  game.db.prepare('UPDATE players SET coins = 300 WHERE id = ?').run(id);
  const request = rid();
  const bought = act('dress', { avatar: look }, request);
  assert.equal(bought.state.coins, 300 - 150 - 70 - 25);
  assert.equal(act('dress', { avatar: look }, request).state.coins, 55); // a retry does not pay twice
  assert.deepEqual(bought.state.wardrobe.toSorted(), ['lips:#c8324a', 'outfit:dress', 'shoes:flats']);
  act('dress', { avatar: plain });
  assert.equal(act('dress', { avatar: look }).state.coins, 55);
  assert.throws(() => game.register('b'.repeat(64), { name: 'Cheater', avatar: look }), code('bad_avatar'));
});

test('the Clothing Shop has other deals every day, only there, and never charges an old price', () => {
  const { clock, game, id, act } = setup();
  const DAY = 86_400_000;
  clock.t = 20_000 * DAY;
  game.db.prepare('UPDATE players SET coins = 1000 WHERE id = ?').run(id);
  const { deals, avatar } = game.state(id);
  assert.equal(Object.keys(deals).length, 4);
  const [deal, price] = Object.entries(deals)[0]!;
  const [part, choice] = deal.split(':') as [string, string];
  const full = catalog.wardrobePrices[part]![choice]!;
  assert.equal(price, Math.round(full * 0.7));
  const look = { ...avatar, [part]: choice };
  assert.throws(() => act('dress', { avatar: look, price }), code('price_changed')); // not in the shop
  assert.throws(() => act('dress', { avatar: look, shop: true, price: full }), code('price_changed'));
  assert.equal(game.state(id).coins, 1000);
  assert.equal(act('dress', { avatar: look, shop: true, price }).state.coins, 1000 - price);
  const seen = new Set<string>();
  for (let day = 0; day < 30; day++) {
    clock.t += DAY;
    Object.keys(game.state(id).deals).forEach((d) => seen.add(d));
  }
  assert.ok(seen.size > 10, `only ${seen.size} different deals in a month`);
});

test('players from before become adventurers once, and keep their colors, hat, coins and wardrobe', () => {
  const { act, game, id } = setup();
  const old = { body: 'woman', skin: '#7c4d32', eyes: '#4c8a4a', style: 'braids', hair: '#a8432a', outfit: 'dress', print: 'dots', hat: 'bow', extra: 'glasses', accent: '#2f62ad' };
  const put = game.db.prepare("INSERT INTO players (token_hash, name, avatar, coins, created_at) VALUES (?, 'Old', ?, 7, 0)");
  const wears = (look: object, n: number) => Number(put.run(`old-${n}`, JSON.stringify(look)).lastInsertRowid);
  game.db.prepare('UPDATE players SET avatar = ?, wardrobe = ?, coins = 1234 WHERE id = ?').run(JSON.stringify(old), JSON.stringify(['outfit:dress', 'print:dots', 'hat:bow', 'extra:glasses', 'style:braids']), id);
  const first = wears({ skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' }, 1); // from the first version, when a look was three colors
  const already = wears({ body: 'man', outfit: 'adventurer', hairdo: '4' }, 2);
  const others = [...Object.entries(catalog.hairstyles), ['woman', catalog.hairstyles.man!] as const].flatMap(([body, styles]) => styles.map((style) => ({ body, style, outfit: 'jeans' })));
  const ids = others.map((look, i) => wears(look, i + 3));
  const lookOf = (one: number) => JSON.parse(String(game.db.prepare('SELECT avatar FROM players WHERE id = ?').get(one)!.avatar)) as Record<string, string>;
  const migrate = () => (game.db.exec('PRAGMA user_version = 14'), (game as unknown as { migrate(): void }).migrate());
  migrate();
  const { avatar, wardrobe, coins } = game.state(id);
  assert.deepEqual(Object.fromEntries(Object.keys(old).map((part) => [part, avatar[part]])), { ...old, outfit: 'adventurer' });
  assert.deepEqual([avatar.hairdo, coins, wardrobe], ['4', 1234, ['outfit:dress', 'print:dots', 'hat:bow', 'extra:glasses', 'style:braids']]);
  assert.deepEqual([lookOf(first).outfit, lookOf(first).hairdo, lookOf(first).skin], ['adventurer', '1', '#d9a37a']);
  assert.equal(lookOf(already).hairdo, '4');
  for (const one of ids) {
    const look = lookOf(one);
    assert.equal(look.outfit, 'adventurer');
    for (const [part, choice] of Object.entries(look)) assert.ok(catalog.avatar[part]!.includes(choice), `${part} ${choice}`);
  }
  // It happens once: whoever puts the old dress on again keeps it on, and it costs nothing.
  assert.equal(act('dress', { avatar: { ...avatar, outfit: 'dress' } }).state.coins, 1234);
  (game as unknown as { migrate(): void }).migrate();
  assert.equal(game.state(id).avatar.outfit, 'dress');
});
