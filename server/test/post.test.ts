import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { Friends } from '../src/friends.ts';
import { catalog, Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';
import { Post } from '../src/post.ts';
import { oldFarms } from './helpers.ts';

const avatar = { skin: '#d9a37a', hair: '#2b1d17', shirt: '#e2574c' };
const code = (c: string) => ({ code: c });
const DAY = 86_400_000;
const { perDay, most, mailbox } = catalog.post;

function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = oldFarms(new Game(':memory:', () => clock.t));
  const friends = new Friends(game);
  const post = new Post(game, friends);
  let made = 0;
  const join = () => {
    const token = (++made).toString(16).padStart(64, '0');
    game.register(token, { name: `Player ${made}`, avatar });
    const id = game.authenticate(token);
    game.addItem(id, 'tomato', 100);
    return id;
  };
  const befriend = (a: number, b: number) => {
    clock.t += 3_600_000;
    friends.ask(a, b);
    friends.ask(b, a);
  };
  const friendship = (a: number, b: number) => friends.of(a).find((f) => f.player === b)!.id;
  let n = 0;
  const send = (a: number, b: number, more: object = {}) => game.act(a, 'send_gift', { friend: friendship(a, b), item: 'tomato', qty: 2, note: 'grew', requestId: `gift-test-${++n}`, ...more });
  const open = (id: number, gift: number, requestId = `gift-test-${++n}`) => game.act(id, 'open_gift', { gift, requestId });
  return { clock, game, friends, post, join, befriend, friendship, send, open };
}

test('a gift leaves one bag, waits in the mailbox, and is opened once', () => {
  const { game, post, join, befriend, send, open } = setup();
  const [a, b, c] = [join(), join(), join()];
  befriend(a, b);
  const told: number[] = [];
  post.onGift = (id) => told.push(id);
  const sent = send(a, b, { requestId: 'the-same-gift' });
  assert.deepEqual(send(a, b, { requestId: 'the-same-gift' }).result, sent.result, 'a repeated request sends nothing more');
  assert.equal(sent.result.to, 'Player 2');
  assert.deepEqual(told, [b]);
  assert.equal(game.state(a).inventory.tomato, 98);
  assert.equal(game.state(b).inventory.tomato, 100);
  assert.deepEqual([game.state(a).gifts, game.state(b).gifts], [0, 1]);
  const [gift] = post.view(b).gifts;
  assert.deepEqual({ ...gift, id: 0, at: 0 }, { id: 0, from: 'Player 1', item: 'tomato', qty: 2, note: 'grew', at: 0 });
  for (const other of [a, c]) assert.throws(() => open(other, Number(gift!.id)), code('gift_gone'));
  assert.deepEqual(post.view(a).sent, [{ to: 'Player 2', item: 'tomato', qty: 2, opened: false }]);
  open(b, Number(gift!.id), 'open-it-once');
  open(b, Number(gift!.id), 'open-it-once');
  assert.throws(() => open(b, Number(gift!.id)), code('gift_gone'));
  assert.equal(game.state(b).inventory.tomato, 102);
  assert.equal(post.view(a).sent[0]!.opened, true);
  assert.deepEqual([post.view(b).gifts.length, game.state(b).gifts], [0, 0]);
});

test('one gift for each friend a day, a few in all, also after ending the friendship', () => {
  const { clock, friends, post, join, befriend, friendship, send, game } = setup();
  const a = join();
  const others = Array.from({ length: perDay + 1 }, join);
  for (const b of others) befriend(a, b);
  clock.t = game.state(a).quests.nextDayAt;
  send(a, others[0]!);
  assert.throws(() => send(a, others[0]!), code('already_given'));
  assert.deepEqual(post.view(a).friends.filter((f) => f.given).map((f) => f.name), ['Player 2']);
  friends.remove(a, { id: friendship(a, others[0]!) });
  friends.ask(a, others[0]!);
  friends.ask(others[0]!, a);
  assert.throws(() => send(a, others[0]!), code('already_given'));
  for (const b of others.slice(1, perDay)) send(a, b);
  assert.equal(post.view(a).left, 0);
  assert.throws(() => send(a, others[perDay]!), code('no_gifts_left'));
  assert.equal(game.state(a).inventory.tomato, 100 - 2 * perDay, 'refused gifts cost nothing');
  clock.t = game.state(a).quests.nextDayAt;
  assert.equal(post.view(a).left, perDay);
  send(a, others[0]!);
});

test('only friends, only real goods, only ready-made notes', () => {
  const { join, befriend, send, friends, friendship, game } = setup();
  const [a, b, c] = [join(), join(), join()];
  befriend(a, b);
  befriend(b, c);
  assert.throws(() => send(a, b, { friend: friendship(b, c) }), code('not_friends'));
  assert.throws(() => send(a, b, { friend: 'x' }), code('not_friends'));
  for (const item of ['tomato_seed', 'feed', 'fence', 'nothing', '__proto__', 5]) assert.throws(() => send(a, b, { item }), code('not_a_gift'));
  for (const qty of [0, -1, 1.5, most + 1, '2']) assert.throws(() => send(a, b, { qty }), code('bad_quantity'));
  for (const note of ['Call me at 555', '', undefined, 'constructor']) assert.throws(() => send(a, b, { note }), code('unknown_note'));
  assert.throws(() => send(a, b, { item: 'cheese' }), code('not_enough_items'));
  const id = friendship(a, b);
  friends.remove(a, { id });
  assert.throws(() => game.act(a, 'send_gift', { friend: id, item: 'tomato', qty: 1, note: 'grew', requestId: 'after-the-end' }), code('not_friends'));
});

test('a full mailbox takes no more, and opened gifts are forgotten after a week', () => {
  const { clock, join, befriend, send, open, post, game } = setup();
  const [a, b] = [join(), join()];
  befriend(a, b);
  for (let i = 0; i < mailbox; i++) {
    clock.t += DAY;
    send(a, b);
  }
  clock.t += DAY;
  assert.throws(() => send(a, b), code('mailbox_full'));
  for (const gift of post.view(b).gifts) open(b, Number(gift.id));
  clock.t += 8 * DAY;
  send(a, b);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM gifts').get()!.n, 1);
});

test('hiding someone removes unopened gifts, and erasing an account leaves no name', () => {
  const { join, befriend, send, open, post, friends, game } = setup();
  const [a, b, c] = [join(), join(), join()];
  befriend(a, b);
  befriend(c, b);
  send(a, b);
  send(c, b);
  friends.forget(b, a);
  assert.deepEqual(post.view(b).gifts.map((g) => g.from), ['Player 3']);
  game.deletePlayer(c);
  const [gift] = post.view(b).gifts;
  assert.equal(gift!.from, null);
  open(b, Number(gift!.id));
  assert.equal(game.state(b).inventory.tomato, 102);
  game.deletePlayer(b);
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM gifts').get()!.n, 0);
});

test('http: the post office needs a login and never shows player ids', async () => {
  const game = oldFarms(new Game(':memory:'));
  const app = createApp(game).listen(0, '127.0.0.1');
  await new Promise((r) => app.once('listening', r));
  const base = `http://127.0.0.1:${(app.address() as AddressInfo).port}/v1`;
  const call = async (n: number, path: string, body?: object) => {
    const res = await fetch(base + path, { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${n.toString(16).padStart(64, '0')}` }, ...(body ? { body: JSON.stringify(body) } : {}) });
    return { status: res.status, data: (await res.json()) as Record<string, any> };
  };
  try {
    assert.equal((await call(1, '/post')).status, 401);
    for (const n of [1, 2]) await call(n, '/register', { name: `Player ${n}`, avatar });
    await call(2, '/friends/add', { code: (await call(1, '/friends')).data.code });
    const { id } = (await call(1, '/friends')).data.requests[0];
    await call(1, '/friends/accept', { id });
    assert.deepEqual((await call(1, '/post')).data, { gifts: [], sent: [], friends: [{ id, name: 'Player 2', given: false }], left: perDay });
    game.addItem(1, 'egg', 1);
    assert.equal((await call(1, '/actions/send_gift', { friend: id, item: 'egg', qty: 1, note: 'enjoy', requestId: 'http-gift-1' })).status, 200);
    assert.equal((await call(2, '/ping', {})).data.gifts, 1);
    assert.deepEqual(Object.keys((await call(2, '/post')).data.gifts[0]).sort(), ['at', 'from', 'id', 'item', 'note', 'qty']);
  } finally {
    app.town.close();
    app.closeAllConnections();
    app.close();
  }
});
