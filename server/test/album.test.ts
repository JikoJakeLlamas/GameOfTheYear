import assert from 'node:assert/strict';
import { test } from 'node:test';
import { allTitles } from '../src/album.ts';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const { pages, goals, full } = catalog.album;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const token = '1'.padStart(64, '0');
  game.register(token, { name: 'Tala', avatar: {} });
  const id = game.authenticate(token);
  let n = 0;
  const act = (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `album-test-${++n}` });
  return { clock, game, id, act, album: () => game.state(id).album };
}

test('everything a player can grow, catch, find or make is on exactly one page', () => {
  const all = [
    ...Object.values(catalog.crops).map((c) => c.produce),
    ...Object.values(catalog.trees).map((t) => t.produce),
    ...new Set(Object.values(catalog.animals).map((a) => a.produce)),
    ...Object.values(catalog.greenhouse.plants).map((p) => p.produce),
    ...Object.keys(catalog.fishing.fish),
    ...Object.keys(catalog.craft.recipes),
    ...Object.values(catalog.forest.kinds).map((k) => k.item),
  ];
  assert.deepEqual(pages.flatMap((p) => p.items).sort(), all.sort());
  const titles = allTitles();
  assert.equal(new Set(titles.values()).size, titles.size);
  for (const { levels } of goals) for (const [i, level] of levels.entries()) assert.ok(level.coins > 0 && level.qty > (levels[i - 1]?.qty ?? 0));
});

test('the first of a kind is new in the album, the next ones are counted', () => {
  const { act, album, clock } = setup();
  for (const x of [8, 9]) act('plant', { x, y: 10, crop: 'tomato' });
  assert.deepEqual(album(), { items: {}, deeds: {}, titles: [], worn: null });
  clock.t += 300_000;
  const first = act('harvest', { x: 8, y: 10 });
  assert.deepEqual(first.result.found, ['tomato']);
  assert.deepEqual(act('harvest', { x: 9, y: 10 }).result.found, undefined);
  assert.deepEqual(album().items, { tomato: 4 });
  assert.deepEqual(album().deeds, { harvest: 4 });
  // Bought or given things do not count.
  act('sell', { item: 'tomato', qty: 1 });
  assert.deepEqual(album().items, { tomato: 4 });
});

test('a full page and a reached goal pay once and give a title to wear', () => {
  const { act, album, game, id } = setup();
  const fish = pages.find((p) => p.id === 'fish')!;
  const [last, ...others] = fish.items;
  assert.deepEqual(game.album.add(id, Object.fromEntries(others.map((f) => [f, 1]))).finished, []);
  const coins = game.state(id).coins;
  assert.throws(() => act('wear_title', { title: 'page:fish' }), code('bad_request'));
  assert.deepEqual(game.album.add(id, { [last!]: 1 }).finished, [{ text: 'Fill the page "Fish"', reward: { coins: fish.coins }, title: fish.title }]);
  assert.equal(game.state(id).coins, coins + fish.coins);
  assert.deepEqual(game.album.add(id, { [last!]: 1 }).finished, []);

  const { levels } = goals.find((g) => g.event === 'reel')!;
  assert.deepEqual(game.album.record(id, 'reel', levels[0]!.qty - 1), []);
  assert.equal(game.album.record(id, 'reel', 1)[0]!.title, levels[0]!.title);
  assert.deepEqual(game.album.record(id, 'reel', 1), []);
  assert.equal(game.album.record(id, 'reel', levels[2]!.qty).length, 2);
  assert.equal(game.state(id).coins, coins + fish.coins + levels.reduce((sum, l) => sum + l.coins, 0));

  assert.equal(act('wear_title', { title: 'page:fish' }).result.title, fish.title);
  act('wear_title', { title: 'reel:2' });
  assert.equal(album().worn, 'reel:2');
  assert.equal(game.album.worn(id), levels[1]!.title);
  for (const title of ['reel:4', 'full', 3, undefined]) assert.throws(() => act('wear_title', { title }), code('bad_request'));
  act('wear_title', { title: null });
  assert.equal(album().worn, null);
  assert.equal(game.album.worn(id), '');

  for (const page of pages) game.album.add(id, Object.fromEntries(page.items.map((i) => [i, 1])));
  assert.ok(album().titles.includes('full'));
  assert.equal(allTitles().get('full'), full.title);
  game.deletePlayer(id);
  for (const table of ['album', 'deeds', 'titles']) assert.equal(game.db.prepare(`SELECT count(*) AS n FROM ${table}`).get()!.n, 0);
});
