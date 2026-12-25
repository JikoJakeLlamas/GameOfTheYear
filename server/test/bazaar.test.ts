import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const rules = catalog.bazaar;
const worth = catalog.items.tomato!.sellPrice!;

function setup(names = ['Tala', 'Kiko', 'Ben']) {
  const clock = { t: Date.UTC(2027, 2, 10, 2) }; // no festival
  const game = oldFarms(new Game(':memory:', () => clock.t));
  let n = 0;
  const graduate = game.db.prepare('INSERT OR REPLACE INTO quest_progress SELECT ?, 0, ?, ?, 1');
  const people = names.map((name, i) => {
    game.register(String(i + 1).padStart(64, '0'), { name, avatar });
    const id = game.authenticate(String(i + 1).padStart(64, '0'));
    for (const q of catalog.quests.guide) graduate.run(id, q.id, q.qty);
    game.addItem(id, 'tomato', 200);
    game.db.prepare('UPDATE players SET coins = 1000 WHERE id = ?').run(id);
    return {
      id,
      act: (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `bazaar-test-${++n}` }),
      state: () => game.state(id),
      browse: (item = '') => game.bazaar.browse(id, new URLSearchParams({ item })),
    };
  });
  return { game, clock, people };
}
type Person = ReturnType<typeof setup>['people'][number];
const put = (who: Person, price = worth, qty = 5) => {
  who.act('offer', { item: 'tomato', qty, price });
  return Number((who.state().bazaar.stall.at(-1) as unknown as { id: number }).id);
};

test('goods wait on the stall, a buyer pays, and the seller collects', () => {
  const { people } = setup();
  const [tala, kiko, ben] = people as [Person, Person, Person];
  const id = put(tala, worth + 1);
  assert.equal(tala.state().inventory.tomato, 195);
  assert.deepEqual(tala.browse().offers, [], 'nobody buys from themselves');
  assert.throws(() => tala.act('buy_offer', { offer: id }), code('offer_gone'));
  assert.deepEqual(kiko.browse(), { item: '', kinds: [{ item: 'tomato', offers: 1 }], offers: [{ id, seller: 'Tala', item: 'tomato', qty: 5, price: worth + 1 }] });
  assert.throws(() => tala.act('take_earnings'), code('nothing_to_collect'));
  const rev = tala.state().rev;
  kiko.act('buy_offer', { offer: id });
  const cost = 5 * (worth + 1);
  assert.deepEqual([kiko.state().coins, kiko.state().inventory.tomato, kiko.state().bazaar.left], [1000 - cost, 205, rules.perDay - 1]);
  assert.ok(tala.state().rev > rev, 'an open game takes the news');
  assert.throws(() => ben.act('buy_offer', { offer: id }), code('offer_gone'));
  assert.throws(() => tala.act('take_back', { offer: id }), code('offer_gone'));
  assert.equal(tala.state().coins, 1000, 'the coins wait');
  assert.equal(tala.act('take_earnings').state.coins, 1000 + cost);
  assert.throws(() => tala.act('take_earnings'), code('nothing_to_collect'));
  assert.deepEqual(tala.state().bazaar.stall, []);
});

test('coins and goods are never made or lost', () => {
  const { people, game } = setup();
  const [tala, kiko] = people as [Person, Person, Person];
  const total = () => {
    const sum = (sql: string) => Number(game.db.prepare(sql).get()!.n);
    return {
      coins: sum('SELECT sum(coins) AS n FROM players') + sum('SELECT coalesce(sum(qty * price), 0) AS n FROM bazaar_offers WHERE sold_at IS NOT NULL'),
      tomatoes: sum("SELECT sum(qty) AS n FROM inventory WHERE item = 'tomato'") + sum('SELECT coalesce(sum(qty), 0) AS n FROM bazaar_offers WHERE sold_at IS NULL'),
    };
  };
  const before = total();
  const [a, b] = [put(tala), put(tala, worth * rules.priceUp)];
  kiko.act('buy_offer', { offer: a });
  assert.deepEqual(total(), before);
  tala.act('take_back', { offer: b });
  assert.deepEqual(total(), before);
  tala.act('take_earnings');
  assert.deepEqual(total(), before);
  game.db.prepare('UPDATE players SET coins = 1 WHERE id = ?').run(kiko.id);
  const c = put(tala);
  assert.throws(() => kiko.act('buy_offer', { offer: c }), code('not_enough_coins'));
  assert.equal(kiko.browse().offers.length, 1, 'it is still for sale');
});

test('prices, amounts and the size of a stall are limited', () => {
  const { people } = setup();
  const [tala] = people as [Person];
  for (const price of [worth - 1, worth * rules.priceUp + 1, worth + 0.5, '3', null]) assert.throws(() => tala.act('offer', { item: 'tomato', qty: 1, price }), code('bad_price'));
  for (const qty of [0, -1, rules.most + 1, 1.5]) assert.throws(() => tala.act('offer', { item: 'tomato', qty, price: worth }), code('bad_quantity'));
  for (const item of ['tomato_seed', 'fence', 'toString', 7]) assert.throws(() => tala.act('offer', { item, qty: 1, price: 5 }), code('not_traded'));
  assert.throws(() => tala.act('offer', { item: 'mango', qty: 1, price: 14 }), code('not_enough_items'));
  assert.throws(() => tala.act('buy_offer', { offer: '1' }), code('bad_request'));
  for (let i = 0; i < rules.offers; i++) put(tala);
  assert.throws(() => put(tala), code('stall_full'));
});

test('a player buys only so many offers a day', () => {
  const { people, clock } = setup(['Tala', 'Kiko', 'Ben']);
  const [tala, kiko, ben] = people as [Person, Person, Person];
  for (let i = 0; i < rules.perDay; i++) {
    kiko.act('buy_offer', { offer: put(i % 2 ? tala : ben) });
    if (i % 2) tala.act('take_earnings');
    else ben.act('take_earnings');
  }
  const id = put(tala);
  assert.equal(kiko.state().bazaar.left, 0);
  assert.throws(() => kiko.act('buy_offer', { offer: id }), code('bought_enough'));
  clock.t += 86_400_000;
  kiko.act('buy_offer', { offer: id });
});

test('what nobody buys leaves the market and waits for its owner', () => {
  const { people, clock } = setup();
  const [tala, kiko] = people as [Person, Person, Person];
  const id = put(tala);
  clock.t += rules.hours * 3_600_000;
  assert.deepEqual(kiko.browse().offers, []);
  assert.throws(() => kiko.act('buy_offer', { offer: id }), code('offer_gone'));
  assert.throws(() => kiko.act('take_back', { offer: id }), code('offer_gone'), 'only the owner takes it back');
  assert.equal(tala.act('take_back', { offer: id }).state.inventory.tomato, 200);
  assert.ok(put(tala) > id, 'a number is never used twice');
});

test('one kind is sorted by price', () => {
  const { people } = setup();
  const [tala, kiko, ben] = people as [Person, Person, Person];
  const [dear, cheap] = [put(tala, worth * 2), put(ben, worth)];
  put(tala, worth + 1, 2);
  assert.deepEqual(kiko.browse('tomato').offers.map((o) => o.price), [worth, worth + 1, worth * 2]);
  assert.deepEqual([kiko.browse('tomato').offers[0]!.id, kiko.browse('tomato').offers[2]!.id], [cheap, dear]);
  assert.deepEqual(kiko.browse('mango').offers, []);
});

test('newcomers, hidden and suspended players do not trade', () => {
  const { people, game } = setup();
  const [tala, kiko, ben] = people as [Person, Person, Person];
  game.db.prepare('DELETE FROM quest_progress WHERE player_id = ?').run(ben.id);
  const id = put(tala);
  assert.throws(() => put(ben), code('finish_guide_first'));
  assert.throws(() => ben.act('buy_offer', { offer: id }), code('finish_guide_first'));
  for (const [a, b] of [[tala, kiko], [kiko, tala]] as const) {
    game.db.prepare('INSERT INTO hidden_players (player_id, hidden_id) VALUES (?, ?)').run(a.id, b.id);
    assert.deepEqual(kiko.browse(), { item: '', kinds: [], offers: [] });
    assert.throws(() => kiko.act('buy_offer', { offer: id }), code('offer_gone'));
    game.db.exec('DELETE FROM hidden_players');
  }
  game.db.prepare("UPDATE players SET suspended_reason = 'x' WHERE id = ?").run(tala.id);
  assert.deepEqual(kiko.browse().offers, []);
  assert.throws(() => kiko.act('buy_offer', { offer: id }), code('offer_gone'));
});

test('hiding goods on the stall brings no free seeds, and an erased player leaves nothing', () => {
  const { people, game } = setup();
  const [tala, kiko] = people as [Person, Person, Person];
  game.db.prepare("DELETE FROM inventory WHERE player_id = ?").run(tala.id);
  game.db.prepare('UPDATE players SET coins = 0 WHERE id = ?').run(tala.id);
  game.addItem(tala.id, 'tomato', 1);
  const { result } = tala.act('offer', { item: 'tomato', qty: 1, price: worth });
  assert.equal(result.help, 0);
  kiko.act('buy_offer', { offer: put(people[2]!) });
  game.deletePlayer(tala.id);
  game.deletePlayer(kiko.id);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM bazaar_offers WHERE seller <> ?').get(people[2]!.id)!.n, 0);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM bazaar_days').get()!.n, 0);
  assert.equal(people[2]!.act('take_earnings').state.coins, 1000 + 5 * worth, 'the seller still gets the coins');
});
