import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Friends } from '../src/friends.ts';
import { catalog, Game } from '../src/game.ts';
import { oldFarms } from './helpers.ts';

const code = (c: string) => ({ code: c });
const DAY = 86_400_000;
const tokenOf = (n: number) => n.toString(16).padStart(64, '0');

function setup() {
  const clock = { t: Date.UTC(2026, 11, 23, 4) }; // a Wednesday
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const friends = new Friends(game);
  let made = 0;
  let n = 0;
  const join = () => {
    game.register(tokenOf(++made), { name: `Player ${made}`, avatar: { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' } });
    const id = game.authenticate(tokenOf(made));
    for (const q of catalog.quests.guide) game.db.prepare('INSERT OR REPLACE INTO quest_progress VALUES (?, 0, ?, ?, 1)').run(id, q.id, q.qty);
    return id;
  };
  const act = (id: number, action: string, body: object = {}) => game.act(id, action, { ...body, requestId: `show-test-${++n}` });
  const animal = (id: number, kind = 'cow', fur = 'golden brown') => {
    const made = game.nursery.born(id, kind, fur);
    game.db.prepare('UPDATE animals SET grown_at = 1 WHERE id = ?').run(made);
    return made;
  };
  const enter = (id: number) => act(id, 'enter_show', { animalId: animal(id) });
  const view = (id: number, query = '') => game.show.view(id, new URLSearchParams(query));
  const vote = (id: number, name: string) => {
    for (let page = 0; page < view(id).pages; page++) {
      const entry = view(id, `page=${page}`).entries.find((e) => e.name === name);
      if (entry) return act(id, 'vote_show', { key: entry.key });
    }
    throw new Error(`${name} is not in the show`);
  };
  return { clock, game, friends, join, act, animal, enter, view, vote };
}

test('one grown and healthy animal of your own a week, and another one starts without votes', () => {
  const { game, join, act, animal, view, vote } = setup();
  const [a, b] = [join(), join()];
  assert.throws(() => act(a, 'enter_show', { animalId: animal(b) }), code('unknown_animal'));
  assert.throws(() => act(a, 'enter_show', { animalId: game.nursery.born(a, 'cow') }), code('too_young_for_show'));
  const ill = animal(a);
  game.db.prepare('INSERT INTO sick_animals (animal_id, player_id, since, until) VALUES (?, ?, ?, ?)').run(ill, a, game.now(), game.now() + DAY);
  assert.throws(() => act(a, 'enter_show', { animalId: ill }), code('too_ill_for_show'));
  const cow = animal(a);
  act(a, 'enter_show', { animalId: cow });
  assert.throws(() => act(a, 'enter_show', { animalId: cow }), code('already_in_show'));
  vote(b, 'Player 1');
  assert.deepEqual(view(a).mine, { animalId: cow, votes: 1, kind: 'cow', fur: 'golden brown' });
  const horse = animal(a, 'horse', 'plain plain');
  act(a, 'enter_show', { animalId: horse });
  assert.equal(view(a).mine!.votes, 0);
  assert.equal(typeof view(b).entries[0]!.coat, 'string');
  // It stays in the show the way it looked, also when it moves to another family.
  act(a, 'rehome', { animalId: horse });
  assert.equal(view(b).entries[0]!.kind, 'horse');
});

test('votes: a few a day, once for each animal, not your own, and only after the first lessons', () => {
  const { clock, game, join, act, enter, view, vote } = setup();
  const a = join();
  const owners = Array.from({ length: catalog.show.votesPerDay + 1 }, join);
  owners.forEach(enter);
  enter(a);
  assert.equal(view(a).entries.length, owners.length, 'your own is not among them');
  assert.ok(!JSON.stringify(view(a).entries).includes('"votes"'), 'nobody sees who is ahead');
  const ownKey = view(owners[0]!).entries.find((e) => e.name === 'Player 1')!.key;
  assert.throws(() => act(a, 'vote_show', { key: ownKey }), code('own_animal'));
  assert.throws(() => act(a, 'vote_show', { key: 'nobody' }), code('left_show'));
  vote(a, 'Player 2');
  assert.throws(() => vote(a, 'Player 2'), code('already_voted'));
  for (let i = 3; i < owners.length + 1; i++) vote(a, `Player ${i}`);
  assert.equal(view(a).votesLeft, 0);
  assert.throws(() => vote(a, `Player ${owners.length + 1}`), code('no_votes_left'));
  clock.t += DAY;
  vote(a, `Player ${owners.length + 1}`);
  game.db.prepare('DELETE FROM quest_progress WHERE player_id = ?').run(owners[0]!);
  assert.throws(() => vote(owners[0]!, 'Player 1'), code('finish_guide_first'));
});

test('the best three win a cup and coins on Monday, and stand on the stage for a week', () => {
  const { clock, game, friends, join, enter, view, vote } = setup();
  const ids = Array.from({ length: 5 }, join);
  ids.forEach(enter);
  const all: [number, string][] = [[1, 'Player 1'], [2, 'Player 1'], [3, 'Player 1'], [0, 'Player 2'], [2, 'Player 2'], [0, 'Player 3']];
  for (const [i, name] of all) { clock.t += 1000; vote(ids[i]!, name); }
  assert.deepEqual(game.ranks.view(ids[4]!, friends, new URLSearchParams('board=show')).rows.map((r) => [r.name, r.points]), [['Player 1', 3], ['Player 2', 2], ['Player 3', 1]]);
  const before = ids.map((id) => game.state(id).coins);
  clock.t = view(ids[0]!).endsAt;
  game.ranks.settle();
  assert.deepEqual(ids.map((id, i) => game.state(id).coins - before[i]!), [...catalog.show.prizes, 0, 0]);
  assert.deepEqual(game.state(ids[0]!).trophies, [{ board: 'show', place: 1, isNew: true }]);
  const now = view(ids[4]!);
  assert.deepEqual([now.entries.length, now.mine], [0, null], 'a new show begins');
  assert.deepEqual(now.champions.map((c) => [c.place, c.name, c.kind, c.fur]), [1, 2, 3].map((i) => [i, `Player ${i}`, 'cow', 'golden brown']));
  clock.t += 7 * DAY;
  game.ranks.settle();
  assert.deepEqual(view(ids[4]!).champions, []);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM show_entries').get()!.n, 0);
});

test('pages hold everyone once, without suspended and hidden players, and deleting a player erases all', () => {
  const { game, join, enter, view, vote } = setup();
  const a = join();
  const others = Array.from({ length: catalog.show.perPage + 3 }, join);
  others.forEach(enter);
  const names = () => Array.from({ length: view(a).pages }, (_, page) => view(a, `page=${page}`).entries.map((e) => e.name)).flat();
  assert.equal(view(a).pages, 2);
  assert.equal(new Set(names()).size, others.length);
  assert.equal(view(a, 'page=2').page, 0);
  assert.equal(view(a, 'page=x').page, 0);
  game.db.prepare("UPDATE players SET suspended_reason = 'x' WHERE id = ?").run(others[0]!);
  game.db.prepare('INSERT INTO hidden_players (player_id, hidden_id) VALUES (?, ?)').run(others[1]!, a);
  assert.equal(names().length, others.length - 2);
  enter(a);
  vote(others[3]!, 'Player 1');
  vote(a, 'Player 5');
  game.deletePlayer(a);
  assert.equal(game.db.prepare('SELECT (SELECT count(*) FROM show_votes) + (SELECT count(*) FROM show_entries WHERE player_id = ?) AS n').get(a)!.n, 0);
});
