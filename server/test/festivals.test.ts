import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const DAY = 86_400_000;
const { giftStars, giftCoins, taskStars, tasksPerDay, list } = catalog.festivals;

function setup(at: number) {
  const clock = { t: at };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.repeat(64);
  game.register(token, { name: 'Tala', avatar });
  const id = game.authenticate(token);
  let n = 0;
  return { game, clock, id, act: (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `festival-test-${++n}` }), view: () => game.state(id).festival };
}

test('festivals follow the calendar of the Philippines, also across new year', () => {
  const { clock, view } = setup(Date.UTC(2026, 11, 15, 15, 59)); // one minute before midnight there
  assert.deepEqual(view(), { stars: 0, now: null, next: { id: 'christmas', startsAt: Date.UTC(2026, 11, 15, 16) } });
  clock.t += 60_000;
  assert.equal(view().now!.id, 'christmas');
  assert.equal(view().now!.endsAt, Date.UTC(2027, 0, 6, 16));
  assert.equal(view().next!.id, 'hearts');
  clock.t = Date.UTC(2027, 0, 6, 15, 59);
  assert.equal(view().now!.id, 'christmas');
  clock.t += 60_000;
  assert.equal(view().now, null);
  const seen = new Set<string>();
  for (let day = 0; day < 366; day++) {
    clock.t += DAY;
    if (view().now) seen.add(view().now!.id);
    assert.ok(view().next, 'there is always a next one');
  }
  assert.equal(seen.size, list.length);
});

test('one gift a day, and stars buy decorations while the festival lasts', () => {
  const { act, view, clock, game, id } = setup(Date.UTC(2026, 11, 20, 2));
  const [prize, cost] = Object.entries(list.find((f) => f.id === 'christmas')!.prizes)[0] as [string, number];
  const { coins } = game.state(id);
  assert.deepEqual(act('festival_gift').state.festival.stars, giftStars);
  assert.equal(game.state(id).coins, coins + giftCoins);
  assert.throws(() => act('festival_gift'), code('gift_opened'));
  assert.throws(() => act('swap_stars', { prize }), code('not_enough_stars'));
  while (view().stars < cost) {
    clock.t += DAY;
    act('festival_gift');
  }
  const before = view().stars;
  act('swap_stars', { prize });
  assert.equal(view().stars, before - cost);
  assert.equal(game.state(id).inventory[prize], 1);
  act('place_decor', { kind: prize, x: 5, y: 9 });
  assert.throws(() => act('place_decor', { kind: prize, x: 6, y: 9 }), code('make_it_first'));
  for (const wrong of ['pumpkin', 'tomato', 'constructor', 3, null]) assert.throws(() => act('swap_stars', { prize: wrong }), code('unknown_prize'));
  assert.equal(game.db.prepare('SELECT count(DISTINCT day) AS n FROM festival_days').get()!.n, 1, 'old days are cleaned up');
  clock.t = Date.UTC(2027, 0, 20);
  assert.throws(() => act('festival_gift'), code('no_festival'));
  assert.throws(() => act('swap_stars', { prize }), code('no_festival'));
  assert.equal(view().stars, before - cost, 'stars are kept for the next one');
  game.deletePlayer(id);
  for (const table of ['festival_days', 'festival_stars']) assert.equal(game.db.prepare(`SELECT count(*) AS n FROM ${table}`).get()!.n, 0);
});

test('every task gives its stars once a day', () => {
  for (const festival of list) {
    const { game, view, clock } = setup(Date.UTC(2026, 6, 1, 2));
    const { festivals } = game;
    festivals.fixed = festival.id;
    const seen = new Set<string>();
    for (let day = 0; day < 40; day++, clock.t += DAY) {
      const before = view().stars;
      assert.equal(view().now!.tasks.length, tasksPerDay);
      for (const { id } of view().now!.tasks) {
        seen.add(id);
        const task = festival.tasks.find((t) => t.id === id)!;
        festivals.record(1, task.event, task.of, task.qty - 1 || 0);
        festivals.record(1, task.event, task.of, 1);
        festivals.record(1, task.event, task.of, task.qty);
        assert.ok(view().now!.tasks.find((t) => t.id === id)!.done, task.text);
      }
      assert.equal(view().stars, before + tasksPerDay * taskStars);
    }
    assert.equal(seen.size, festival.tasks.length, `${festival.id}: every task comes up`);
    for (const { event, of } of festival.tasks) {
      assert.ok(['gather', 'harvest', 'craft', 'greet', 'feed', 'reel', 'sell'].includes(event), event);
      if (event === 'gather' && of) assert.ok(Object.values(catalog.forest.kinds).some((k) => k.item === of), of);
    }
    for (const prize of [...Object.keys(festival.prizes), festival.icon]) {
      assert.ok(catalog.items[prize] && catalog.items[prize].sellPrice === undefined, prize);
      assert.ok(catalog.decor[prize] && catalog.decor[prize].price === undefined, prize);
    }
  }
});

test('ordinary play counts for the festival too', () => {
  const { act, view, game } = setup(Date.UTC(2026, 11, 24, 2));
  const task = view().now!.tasks.map(({ id }) => list.find((f) => f.id === 'christmas')!.tasks.find((t) => t.id === id)!).find((t) => t.event === 'gather' || t.event === 'harvest' || t.event === 'craft');
  assert.ok(task, 'one of three tasks can be done alone');
  assert.equal(game.festivals.record(1, 'nothing', undefined, 1).changed, false);
  let finished: { text: string; reward: object }[] = [];
  if (task.event === 'gather') {
    for (const [spot, { kind }] of catalog.forest.spots.entries())
      if (!finished.length && (!task.of || catalog.forest.kinds[kind]!.item === task.of)) finished = (act('gather', { spot }).result as { quests: typeof finished }).quests.filter((q) => q.text === task.text);
    assert.deepEqual(finished, [{ text: task.text, reward: { stars: taskStars } }]);
  } else {
    act('gather', { spot: 0 });
    assert.equal(view().stars, 0);
  }
});
