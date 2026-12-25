import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Friends } from '../src/friends.ts';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const { waterSaves, perDay, paid } = catalog.help;

function setup() {
  const clock = { t: Date.UTC(2027, 2, 10, 2) }; // no festival
  const game = oldFarms(new Game(':memory:', () => clock.t));
  game.weather.fixed = 'sunny';
  const friends = new Friends(game);
  let n = 0;
  const join = (digit: string, name: string) => {
    const token = digit.padStart(64, '0');
    game.register(token, { name, avatar });
    const id = game.authenticate(token);
    return { id, act: (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `helpers-test-${++n}` }), state: () => game.state(id) };
  };
  const [owner, helper, stranger] = [join('1', 'Tala'), join('2', 'Kiko'), join('3', 'Ben')];
  friends.ask(helper.id, owner.id);
  const friendship = Number(game.db.prepare('SELECT id FROM friends').get()!.id);
  friends.accept(owner.id, { id: friendship });
  const visit = (who = helper) => game.ranks.visit(who.id, owner.id, friends.areFriends(who.id, owner.id));
  return { game, clock, friends, friendship, owner, helper, stranger, visit };
}

test('a friend waters once and harvests into the bag of the owner', () => {
  const { clock, owner, helper, visit, game } = setup();
  for (let x = 5; x < 8; x++) owner.act('plant', { x, y: 10, crop: 'tomato' });
  assert.throws(() => helper.act('help', { what: 'water', x: 5, y: 10 }), code('cannot_help')); // not there yet
  assert.equal(visit()!.mayHelp, true);
  const was = owner.state().plantings[0]!;
  const coins = helper.state().coins;
  const { result } = helper.act('help', { what: 'water', x: 5, y: 10 });
  const now = owner.state().plantings[0]!;
  assert.equal(now.watered, true);
  assert.equal(Number(was.readyAt) - Number(now.readyAt), (Number(was.readyAt) - clock.t) * waterSaves);
  assert.equal((result as unknown as { readyAt: number }).readyAt, now.readyAt);
  assert.equal(helper.state().coins, coins + 1);
  assert.equal(helper.state().energy.amount, 99);
  assert.throws(() => helper.act('help', { what: 'water', x: 5, y: 10 }), code('already_watered'));
  assert.throws(() => helper.act('help', { what: 'water', x: 9, y: 10 }), code('nothing_planted'));
  assert.throws(() => helper.act('help', { what: 'harvest', x: 6, y: 10 }), code('not_ready'));
  clock.t += 3_600_000;
  assert.throws(() => helper.act('help', { what: 'water', x: 6, y: 10 }), code('already_ripe'));
  const { yield: crop } = catalog.crops.tomato!;
  const had = owner.state().inventory.tomato ?? 0;
  const mine = helper.state().inventory;
  const done = helper.act('help', { what: 'harvest', x: 6, y: 10 }).result as unknown as { gone: object[]; amount: number };
  assert.deepEqual([done.gone, done.amount], [[{ x: 6, y: 10 }], crop]);
  assert.equal(owner.state().inventory.tomato, had + crop);
  assert.deepEqual(helper.state().inventory, mine, 'the helper takes nothing');
  assert.equal(Number(game.db.prepare('SELECT points FROM rank_points WHERE player_id = ?').get(owner.id)!.points), crop * catalog.items.tomato!.sellPrice!);
  assert.equal(game.db.prepare('SELECT 1 FROM rank_points WHERE player_id = ?').get(helper.id), undefined);
  assert.equal(game.db.prepare("SELECT amount FROM quest_progress WHERE player_id = ? AND quest = 'harvest'").get(helper.id), undefined, 'and it is not their harvest');
  assert.deepEqual(owner.state().helpers.log, [{ name: 'Kiko', watered: 1, harvested: 1 }]);
  assert.equal(game.helpers.waiting(owner.id), 2);
  owner.act('thank_helpers');
  assert.deepEqual(owner.state().helpers, { open: true, log: [] });
});

test('the basket of the owner and ripe trees work for helpers too', () => {
  const { clock, owner, helper, visit, game } = setup();
  game.addItem(owner.id, 'calamansi_sapling', 1);
  game.addItem(owner.id, catalog.supplies.basket.item, 1);
  owner.act('plant_tree', { kind: 'calamansi', x: 12, y: 10 });
  for (let x = 5; x < 8; x++) owner.act('plant', { x, y: 10, crop: 'tomato' });
  clock.t += 7 * 86_400_000;
  visit();
  assert.equal((helper.act('help', { what: 'harvest', x: 6, y: 10 }).result as unknown as { gone: object[] }).gone.length, 3);
  const { produce, yield: fruit } = catalog.trees.calamansi!;
  const picked = helper.act('help', { what: 'pick', x: 12, y: 10 }).result as unknown as { readyAt: number };
  assert.ok(picked.readyAt > clock.t);
  assert.equal(owner.state().inventory[produce], fruit);
  assert.throws(() => helper.act('help', { what: 'pick', x: 12, y: 10 }), code('not_ready'));
  assert.deepEqual(owner.state().helpers.log, [{ name: 'Kiko', watered: 0, harvested: 4 }]);
});

test('the owner decides who may help', () => {
  const { owner, helper, stranger, visit, friends, friendship, game } = setup();
  for (let x = 5; x < 9; x++) owner.act('plant', { x, y: 10, crop: 'tomato' });
  const water = (x: number, who = helper) => who.act('help', { what: 'water', x, y: 10 });
  assert.equal(visit(stranger)!.mayHelp, false);
  assert.throws(() => water(5, stranger), code('cannot_help'));
  visit();
  water(5);
  owner.act('set_helper', { friend: friendship, ok: false });
  assert.equal(friends.list(owner.id, () => false).friends[0]!.helps, false);
  assert.equal(friends.list(helper.id, () => false).friends[0]!.helps, true, 'each side decides alone');
  assert.throws(() => water(6), code('cannot_help'));
  owner.act('set_helper', { friend: friendship, ok: true });
  water(6);
  owner.act('set_help', { open: false });
  assert.equal(visit()!.mayHelp, false);
  assert.throws(() => water(7), code('cannot_help'));
  owner.act('set_help', { open: true });
  owner.act('set_visits', { who: 'nobody' });
  assert.throws(() => water(7), code('cannot_help'));
  owner.act('set_visits', { who: 'friends' });
  assert.throws(() => stranger.act('set_helper', { friend: friendship, ok: false }), code('request_gone'));
  for (const bad of [{ friend: friendship }, { friend: 'x', ok: true }]) assert.throws(() => owner.act('set_helper', bad), code('bad_request'));
  assert.throws(() => owner.act('set_help', { open: 1 }), code('bad_request'));
  for (const bad of [{ what: 'steal', x: 7, y: 10 }, { x: 7, y: 10 }]) assert.throws(() => helper.act('help', bad), code('bad_request'));
  assert.throws(() => helper.act('help', { what: 'water', x: '7', y: 10 }), code('bad_tile'));
  friends.remove(owner.id, { id: friendship });
  assert.throws(() => water(7), code('cannot_help'));
  game.deletePlayer(helper.id);
  for (const table of ['help_log', 'help_days', 'help_refused']) assert.equal(game.db.prepare(`SELECT count(*) AS n FROM ${table}`).get()!.n, 0, table);
  game.deletePlayer(owner.id);
});

test('help has a daily limit, and only the first few pay', () => {
  const { owner, helper, visit, game, clock } = setup();
  game.addItem(owner.id, 'tomato_seed', perDay + 1);
  for (let i = 0; i <= perDay; i++) owner.act('plant', { x: i % 20, y: 9 + Math.floor(i / 20), crop: 'tomato' });
  visit();
  const { coins } = helper.state();
  const water = (i: number) => helper.act('help', { what: 'water', x: i % 20, y: 9 + Math.floor(i / 20) });
  for (let i = 0; i < perDay; i++) water(i);
  const reached = catalog.album.goals.find((g) => g.event === 'help')!.levels.filter((l) => l.qty <= perDay);
  assert.equal(helper.state().coins, coins + paid + reached.reduce((sum, l) => sum + l.coins, 0));
  assert.throws(() => water(perDay), code('helped_enough'));
  clock.t += 86_400_000;
  helper.act('help', { what: 'harvest', x: perDay % 20, y: 9 + Math.floor(perDay / 20) });
});
