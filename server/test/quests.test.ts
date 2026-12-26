import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const TOKEN = 'a'.repeat(64);
const PROFILE = { name: 'Tala', avatar: { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' } };
const HOUR = 3_600_000;
let n = 0;

function setup(old = true) {
  const clock = { t: Date.UTC(2026, 11, 24, 2) }; // 10 in the morning in the Philippines
  const game = new Game(':memory:', () => clock.t);
  if (old) oldFarms(game);
  game.register(TOKEN, PROFILE);
  const id = game.authenticate(TOKEN);
  const act = (action: string, params: object, requestId = `quest-req-${++n}`) => {
    const { result, state } = game.act(id, action, { ...params, requestId });
    return { state, done: (result as { quests: { text: string }[] }).quests.map((q) => q.text) };
  };
  const plant = (count: number, y: number) => {
    let last!: ReturnType<typeof act>;
    for (let x = 0; x < count; x++) last = act('plant', { x, y, crop: 'tomato' });
    return last;
  };
  const harvest = (count: number, y: number) => {
    let last!: ReturnType<typeof act>;
    for (let x = 0; x < count; x++) last = act('harvest', { x, y });
    return last;
  };
  return { clock, game, id, act, plant, harvest };
}

test('the guide leads from the first seed to the first egg and pays once per quest', () => {
  const { clock, game, id, act, plant, harvest } = setup(false);
  act('settle', { house: { x: 7, y: 2 }, field: { x: 0, y: 10 } });
  assert.deepEqual(game.state(id).quests, { guide: { id: 'plant', step: 1, amount: 0 }, daily: null, nextDayAt: Date.UTC(2026, 11, 24, 16) });
  assert.deepEqual(game.state(id).animals, [], 'the llama comes later');
  const planted = plant(3, 10);
  assert.deepEqual(planted.done, ['Plant 3 crops']);
  assert.equal(planted.state.coins, 25);
  clock.t += 300_000;
  const harvested = harvest(3, 10);
  assert.deepEqual(harvested.done, ['Harvest 6 crops']);
  assert.equal(harvested.state.inventory.tomato_seed, 12);
  const sale = `quest-req-sale`;
  assert.deepEqual(act('sell', { item: 'tomato', qty: 6 }, sale).done, ['Sell 6 crops']);
  // A repeated request pays nothing more.
  assert.equal(act('sell', { item: 'tomato', qty: 6 }, sale).state.coins, 25 + 18 + 10);

  assert.deepEqual(game.recordQuest(id, 'visit')!.map((q) => q.text), ['Visit the town']);
  assert.equal(game.recordQuest(id, 'visit'), null);
  assert.deepEqual(game.recordQuest(id, 'greet')!.map((q) => q.text), ['Say something in town']);
  assert.equal(game.state(id).coins, 73);
  assert.throws(() => act('buy_animal', { kind: 'chicken' }), { code: 'no_pen' });
  assert.deepEqual(act('buy_building', { kind: 'chicken' }).done, []);
  assert.deepEqual(act('place_building', { kind: 'chicken', x: 13, y: 8 }).done, ['Build a chicken coop']);
  // The chicken costs more than the first quests give, so the farm has to earn the rest.
  assert.throws(() => act('buy_animal', { kind: 'chicken' }), { code: 'not_enough_coins' });
  for (let round = 0; game.state(id).coins < catalog.animals.chicken!.buyPrice!; round++) {
    assert.ok(round < 3, 'and that takes no more than three harvests');
    const seeds = Math.min(12, game.state(id).inventory.tomato_seed!);
    plant(seeds, 12);
    clock.t += 300_000;
    harvest(seeds, 12);
    act('sell', { item: 'tomato', qty: seeds * 2 });
    act('buy', { item: 'tomato_seed', qty: 12 });
  }
  assert.deepEqual(act('buy_animal', { kind: 'chicken' }).done, ['Get a chicken']);
  clock.t += 600_000;
  assert.deepEqual(act('feed', { kind: 'chicken' }).done, ['Feed a chicken']);
  clock.t += 600_000;
  assert.deepEqual(act('collect', { kind: 'chicken' }).done, ['Collect an egg']);
  game.db.prepare("INSERT OR REPLACE INTO inventory VALUES (?, 'tomato', 4)").run(id);
  assert.deepEqual(act('craft', { item: 'tomato_sauce', qty: 1 }).done, ['Make something']);
  assert.deepEqual(act('eat_out', { item: 'coffee' }).done, ['Have a snack in town']);
  act('cast', {});
  clock.t += 6000;
  assert.deepEqual(act('reel', {}).done, ['Catch a fish']);
  game.db.prepare("INSERT INTO inventory VALUES (?, 'banana_sapling', 1)").run(id);
  assert.deepEqual(act('plant_tree', { x: 5, y: 15, kind: 'banana' }).done, ['Plant a fruit tree']);
  // Trading opens here. What follows is extra.
  assert.equal(game.guideDone(id), true);
  assert.deepEqual(act('place_decor', { x: 8, y: 15, kind: 'path' }).done, ['Decorate your farm']);
  assert.deepEqual(game.recordQuest(id, 'meet')!.map((q) => q.text), ['Look for friends']);
  assert.equal(game.recordQuest(id, 'meet'), null);
  game.db.exec('UPDATE players SET points = 399');
  const up = act('plant', { x: 0, y: 17, crop: 'tomato' }).state;
  assert.deepEqual(act('rename', { animalId: up.animals.find((a) => a.kind === 'llama')!.id, name: 'Bituin' }).done, ['Name your llama']);
  assert.equal(game.state(id).quests.guide, null);
});

test('daily quests stay the same all day, pay once, and change at midnight in the Philippines', () => {
  const { clock, game, id, act, plant, harvest } = setup();
  plant(3, 10);
  clock.t += 300_000;
  harvest(3, 10);
  act('sell', { item: 'tomato', qty: 6 });
  const first = game.state(id).quests.daily!;
  assert.equal(first.length, 3);
  assert.ok(first.every((q) => q.amount === 0 && !q.done));
  game.db.prepare('UPDATE players SET coins = 50000').run();
  // An animal bought today changes nothing before tomorrow.
  act('buy_animal', { kind: 'chicken' });
  for (const kind of Object.keys(catalog.animals).filter((k) => !['llama', 'chicken'].includes(k))) act('buy_animal', { kind });
  act('buy', { item: 'mango_sapling', qty: 1 });
  act('plant_tree', { x: 5, y: 15, kind: 'mango' });
  const friend = Number(game.db.prepare("INSERT INTO players (token_hash, name, avatar, coins, created_at) VALUES ('x', 'Friend', '{}', 0, 0)").run().lastInsertRowid);
  game.db.prepare("INSERT INTO friends (asker, answerer, status, at) VALUES (?, ?, 'friends', ?)").run(friend, id, clock.t);
  assert.deepEqual(game.state(id).quests.daily!.map((q) => q.id), first.map((q) => q.id));

  const seen = new Set<string>();
  for (let day = 0; day < 90; day++) {
    for (const { id: questId } of game.state(id).quests.daily!) {
      seen.add(questId);
      const quest = catalog.quests.daily.find((q) => q.id === questId)!;
      const before = game.state(id).coins;
      const record = () => game['transaction'](() => game['quests'].record(id, quest.event, quest.of, quest.qty));
      if (game.state(id).quests.daily!.find((q) => q.id === questId)!.done) continue;
      assert.ok(record().finished.some((f) => f.text === quest.text));
      assert.ok(game.state(id).coins >= before + quest.reward.coins!);
      const paid = game.state(id).coins;
      assert.equal(record().finished.length, 0);
      assert.equal(game.state(id).coins, paid);
    }
    clock.t = game.state(id).quests.nextDayAt - 1;
    assert.ok(game.state(id).quests.daily!.every((q) => q.done));
    clock.t += 1;
    assert.ok(game.state(id).quests.daily!.every((q) => !q.done && q.amount === 0));
    clock.t += HOUR;
  }
  assert.equal(seen.size, catalog.quests.daily.length, 'every daily quest comes up');
  assert.ok(Number(game.db.prepare('SELECT count(*) AS n FROM quest_progress WHERE day > 0').get()!.n) <= 3, 'old days are cleaned up');
  game.db.exec('DELETE FROM friends');
  game.deletePlayer(id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM quest_progress').get()!.n, 0);
});

test('every quest in the catalog can be finished', () => {
  const { guide, daily, dailyAfter, graduateAfter } = catalog.quests;
  for (const id of [dailyAfter, graduateAfter]) assert.ok(guide.some((q) => q.id === id));
  for (const list of [guide, daily]) assert.equal(new Set(list.map((q) => q.id)).size, list.length);
  const produce = Object.values(catalog.crops).map((c) => c.produce);
  for (const q of [...guide, ...daily]) {
    const allowed = {
      tend: [],
      lay_ground: ['soil', ...catalog.farm.paths],
      place_decor: [],
      meet: [],
      deliver: [],
      place_building: Object.keys(catalog.buildings),
      plant: Object.keys(catalog.crops), harvest: produce, sell: Object.keys(catalog.items), craft: Object.keys(catalog.craft.recipes), eat_out: [], plant_tree: Object.keys(catalog.trees), pick: Object.values(catalog.trees).map((t) => t.produce), reel: Object.keys(catalog.fishing.fish), gather: Object.values(catalog.forest.kinds).map((k) => k.item), help: [], rename: [], visit: [], greet: [], send_gift: [],
      own: Object.keys(catalog.animals), feed: Object.keys(catalog.animals), collect: Object.values(catalog.animals).map((a) => a.produce),
    }[q.event] as string[] | undefined;
    assert.ok(allowed && (!q.of || allowed.includes(q.of)), q.text);
    for (const item of Object.keys(q.reward.items ?? {})) assert.ok(catalog.items[item], item);
    assert.ok(!q.needs || ['tree', 'friend'].includes(q.needs) || catalog.animals[q.needs]);
  }
});
