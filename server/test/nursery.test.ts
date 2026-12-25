import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const { nursery, animals } = catalog;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const luck = { next: [] as number[] };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  game.random = () => luck.next.shift() ?? 0.99;
  const player = (n: string) => {
    const token = n.padStart(64, '0');
    game.register(token, { name: 'Tala', avatar: {} });
    const id = game.authenticate(token);
    let r = 0;
    return {
      id,
      act: (action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `nursery-${n}-${++r}` }),
      of: (kind: string) => game.state(id).animals.filter((a) => a.kind === kind),
    };
  };
  const me = player('1');
  const other = player('2');
  game.db.exec('UPDATE players SET coins = 50000');
  game.addItem(me.id, 'feed', 500);
  return { clock, luck, game, ...me, other };
}
const fur = (game: Game, id: unknown, value: string) => game.db.prepare('UPDATE animals SET fur = ? WHERE id = ?').run(value, id as number);

test('a baby takes the coat of one parent and the markings of the other, and the parents rest', () => {
  const { act, clock, game, luck, of, id } = setup();
  act('buy_animal', { kind: 'cow' });
  act('buy_animal', { kind: 'cow' });
  const [one, two] = of('cow').map((c) => c.id) as number[];
  fur(game, one, 'brown black');
  fur(game, two, 'cream gray');
  const pair = { one, other: two };
  assert.throws(() => act('breed', pair), code('parents_too_young'));
  clock.t += animals.cow!.growSeconds * 1000;
  assert.throws(() => act('breed', { one, other: one }), code('bad_pair'));
  game.sicken(id, two!);
  assert.throws(() => act('breed', pair), code('parents_ill'));
  game.db.exec('DELETE FROM sick_animals');
  luck.next = [0.1, 0.99];
  const { result } = act('breed', pair);
  assert.equal(result.fur, 'brown gray');
  assert.equal(game.state(id).inventory.feed, 500 - animals.cow!.feed * nursery.feedTimes);
  const baby = of('cow').find((c) => c.id === result.id)!;
  assert.deepEqual([baby.fur, baby.bornAt, baby.readyAt], ['brown gray', clock.t, null]);
  assert.throws(() => act('breed', pair), code('parents_resting'));
  clock.t += animals.cow!.growSeconds * nursery.restTimes * 1000;
  luck.next = [0.9, 0.99];
  assert.equal(act('breed', pair).result.fur, 'cream black');
  clock.t += animals.cow!.growSeconds * nursery.restTimes * 1000;
  assert.throws(() => act('breed', pair), code('pen_full'));
});

test('now and then a baby has a color that neither parent has', () => {
  const { act, clock, luck, of } = setup();
  for (let i = 0; i < 2; i++) act('buy_animal', { kind: 'chicken' });
  clock.t += animals.chicken!.growSeconds * 1000;
  const [one, two] = of('chicken').map((c) => c.id);
  luck.next = [0.1, 0, 0.1, 0.999];
  assert.equal(act('breed', { one, other: two }).result.fur, `${nursery.colors.at(-1)!.id} plain`);
  assert.ok(nursery.colors.at(-1)!.rare);
});

test('babies from the Market never have a rare color', () => {
  const { game, luck } = setup();
  const rare = new Set(nursery.colors.filter((c) => c.rare).map((c) => c.id));
  const seen = new Set<string>();
  for (let i = 0; i < 40; i++) {
    luck.next = [i % 4 ? 0 : 0.99, i / 40, i % 2 ? 0 : 0.9];
    for (const gene of game.nursery.shopFur().split(' ')) seen.add(gene);
  }
  assert.equal(seen.size, nursery.colors.length - rare.size);
  assert.ok([...seen].every((gene) => !rare.has(gene)));
});

test('a foal takes the coat of one parent', () => {
  const { act, clock, luck, of } = setup();
  for (let i = 0; i < 2; i++) act('buy_animal', { kind: 'horse' });
  clock.t += animals.horse!.growSeconds * 1000;
  const [one, two] = of('horse');
  assert.notEqual(one!.coat, two!.coat);
  luck.next = [0.9, 0.99];
  const { result } = act('breed', { one: one!.id, other: two!.id });
  assert.equal(result.coat, two!.coat);
  assert.equal(of('horse')[2]!.coat, two!.coat);
});

test('only own animals of one kind pair up, and the llama is no part of it', () => {
  const { act, clock, of, other } = setup();
  act('buy_animal', { kind: 'cow' });
  act('buy_animal', { kind: 'goat' });
  other.act('buy_animal', { kind: 'cow' });
  clock.t += 10 * 86_400_000;
  const cow = of('cow')[0]!.id;
  const llama = of('llama')[0]!.id;
  assert.throws(() => act('breed', { one: cow, other: of('goat')[0]!.id }), code('bad_pair'));
  assert.throws(() => act('breed', { one: llama, other: llama }), code('bad_pair'));
  for (const wrong of [other.of('cow')[0]!.id, 999, '1', null, undefined]) {
    assert.throws(() => act('breed', { one: cow, other: wrong }), code('unknown_animal'));
    assert.throws(() => act('rehome', { animalId: wrong }), code('unknown_animal'));
  }
  assert.throws(() => act('rehome', { animalId: llama }), code('stays_with_you'));
});

test('a new family pays a little, also for a horse that was ridden or ill', () => {
  const { act, clock, game, of, id } = setup();
  act('buy_animal', { kind: 'horse' });
  clock.t += animals.horse!.growSeconds * 1000;
  const horse = of('horse')[0]!.id as number;
  act('ride', { kind: 'horse', animalId: horse });
  game.sicken(id, horse);
  const { coins } = game.state(id);
  const paid = act('rehome', { animalId: horse }).result.coins as number;
  assert.equal(paid, animals.horse!.buyPrice! * nursery.rehome);
  assert.equal(game.state(id).coins, coins + paid);
  assert.deepEqual([of('horse'), game.state(id).horse, game.state(id).ride], [[], null, null]);
  for (const [kind, { buyPrice }] of Object.entries(animals)) if (buyPrice) assert.ok(nursery.rehome * buyPrice < buyPrice / 2, kind);
});
