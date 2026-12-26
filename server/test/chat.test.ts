import assert from 'node:assert/strict';
import { once } from 'node:events';
import type { AddressInfo } from 'node:net';
import { after, test } from 'node:test';
import { WebSocket } from 'ws';
import { Admin } from '../src/admin.ts';
import { clean, Manners, MOST_LETTERS } from '../src/chat.ts';
import { Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';

type Message = Record<string, any>;
const token = (n: number) => n.toString(16).padStart(64, '0');
const apps: ReturnType<typeof createApp>[] = [];
after(() => apps.forEach((a) => (a.town.close(), a.closeAllConnections(), a.close())));

async function setup() {
  const clock = { t: 1_800_000_000_000 };
  const game = new Game(':memory:', () => clock.t);
  const app = createApp(game, { adminRemote: false });
  apps.push(app);
  app.listen(0, '127.0.0.1');
  await once(app, 'listening');
  const url = `ws://127.0.0.1:${(app.address() as AddressInfo).port}/v1/town`;
  const open = async (n: number, at: 'town' | 'home' = 'town') => {
    game.register(token(n), { name: `Player ${n}`, avatar: {} });
    const socket = new WebSocket(url + (at === 'home' ? '?at=home' : ''), { headers: { authorization: `Bearer ${token(n)}` } });
    const heard: Message[] = [];
    const closed = once(socket, 'close').then(([code]) => Number(code));
    socket.on('message', (d) => heard.push(JSON.parse(String(d))));
    const next = async (t: string): Promise<Message> => {
      for (let i = 0; i < 700; i++) {
        const at = heard.findIndex((m) => m.t === t);
        if (at >= 0) return heard.splice(at, 1)[0]!;
        await new Promise((r) => setTimeout(r, 10));
      }
      throw new Error(`Player ${n} never heard ${t}`);
    };
    await next('welcome');
    const chat = (text: unknown, to: object = {}) => {
      clock.t += 2000;
      socket.send(JSON.stringify({ t: 'chat', text, ...to }));
    };
    return { socket, heard, next, closed, chat, send: (m: object) => socket.send(JSON.stringify(m)), player: game.authenticate(token(n)) };
  };
  const befriend = (a: number, b: number) => Number(game.db.prepare("INSERT INTO friends (asker, answerer, status, at) VALUES (?, ?, 'friends', 0)").run(a, b).lastInsertRowid);
  return { game, app, clock, open, befriend };
}

test('chat is one short line without bad words, links or phone numbers', () => {
  assert.equal(clean('  Hello\n\n  po,  kumusta?  '), 'Hello po, kumusta?');
  assert.equal(clean('Ñ'.repeat(90)).length, MOST_LETTERS);
  assert.equal(clean('Hi\u{1F600}\u200b\u202e there'), 'Hi there');
  for (const text of ['', ' \n ', '\u{1F600}']) assert.equal(clean(text), '');
  for (const bad of ['fuck', 'FUUUCK!', 'g4go', 'Putangina', 'p*u*t*a', 'sh1t.']) assert.equal(clean(`you ${bad} there`), 'you *** there', bad);
  for (const fine of ['Nigeria', 'reputation', 'Scunthorpe', 'cocktail', 'puting pusa', 'cook dito', 'classic', 'I have 20 tomatoes, 15 eggs']) assert.equal(clean(fine), fine);
  for (const hidden of ['0917 123 4567', '+63-917-123-4567', 'www.free-cash.xyz', 'https://a.b/c', 'me@mail.com', 'freecash.com/x']) assert.equal(clean(`go ${hidden} now`), 'go *** now', hidden);
});

test('nobody can flood the chat', () => {
  const clock = { t: 0 };
  const manners = new Manners(() => clock.t);
  const say = (text: string, wait: number, who = 1) => {
    clock.t += wait;
    const no = manners.refuses(who, text);
    if (!no) manners.said(who, text);
    return no;
  };
  assert.deepEqual([say('a', 0), say('b', 100), say('b', 1500), say('B', 1500), say('b', 0, 2), say('b', 40_000)], [null, 'slow', null, 'same', null, null]);
  const all = Array.from({ length: 20 }, (_, i) => say(`line ${i}`, 1600));
  assert.equal(all.filter((no) => !no).length, 11, 'twelve in a minute, with the one before');
  assert.equal(say('later', 60_000), null);
});

test('everyone in town reads what is said there, and nothing is kept', async () => {
  const { game, open } = await setup();
  const [a, b] = [await open(1), await open(2)];
  await a.next('join');
  b.chat('  Kumusta   kayo?  ');
  const got = await a.next('chat');
  assert.deepEqual(got, { t: 'chat', id: got.id, name: 'Player 2', text: 'Kumusta kayo?', mine: false, secret: false });
  assert.deepEqual(await b.next('chat'), { ...got, mine: true });
  for (const odd of [7, null, '', ['x'], { a: 1 }]) b.chat(odd);
  b.chat('Kumusta kayo?');
  assert.equal((await b.next('chat_no')).why, 'same');
  assert.equal(a.heard.some((m) => m.t === 'chat'), false);
  const tables = game.db.prepare("SELECT name FROM sqlite_master WHERE type = 'table'").all().map((t) => String(t.name));
  assert.ok(!tables.some((t) => JSON.stringify(game.db.prepare(`SELECT * FROM "${t}"`).all()).includes('Kumusta')), 'no table has it');
});

test('a private message reaches one player only', async () => {
  const { open } = await setup();
  const [a, b, c] = [await open(1), await open(2), await open(3)];
  const at = (await a.next('join')).person.id;
  a.chat('Psst', { to: at });
  const got = await b.next('chat');
  assert.deepEqual([got.name, got.text, got.secret, got.mine, got.with, got.friend], ['Player 1', 'Psst', true, false, 'Player 1', 0]);
  const own = await a.next('chat');
  assert.deepEqual([own.mine, own.with, own.to], [true, 'Player 2', at]);
  b.chat('Yes?', { to: got.to });
  assert.equal((await a.next('chat')).text, 'Yes?');
  a.chat('Hello?', { to: 999 });
  assert.equal((await a.next('chat_no')).why, 'gone');
  assert.equal(c.heard.some((m) => m.t === 'chat'), false);
});

test('friends write to each other from their farms', async () => {
  const { app, open, befriend } = await setup();
  const [a, b, c] = [await open(1, 'home'), await open(2, 'home'), await open(3)];
  const friend = befriend(a.player, b.player);
  assert.equal(app.town.size, 1, 'players at home are not in town');
  a.chat('Hi!', { friend });
  const got = await b.next('chat');
  assert.deepEqual([got.text, got.id, got.with, got.to, got.friend], ['Hi!', 0, 'Player 1', 0, friend]);
  a.chat('Hello all');
  assert.equal((await a.next('chat_no')).why, 'alone');
  c.chat('Not yours', { friend });
  assert.equal((await c.next('chat_no')).why, 'not_friends');
  for (const m of [{ t: 'say', what: 'hello' }, { t: 'move', x: 1, z: 1 }, { t: 'visit', id: 1 }]) a.send(m); // only for places with others
  b.socket.close();
  await b.closed;
  await new Promise((r) => setTimeout(r, 50));
  a.chat('Still there?', { friend });
  assert.equal((await a.next('chat_no')).why, 'offline');
  assert.equal(a.heard.some((m) => m.t === 'say'), false);
  assert.equal(c.heard.some((m) => ['chat', 'join', 'moves'].includes(m.t)), false);
});

test('opening the game at home does not take a player out of town', async () => {
  const { app, open } = await setup();
  const a = await open(1);
  const url = `ws://127.0.0.1:${(app.address() as AddressInfo).port}/v1/town?at=home`;
  const [code] = await once(new WebSocket(url, { headers: { authorization: `Bearer ${token(1)}` } }), 'close');
  assert.equal(code, 4001);
  assert.equal(a.socket.readyState, WebSocket.OPEN);
  // The other way round, town wins.
  const b = await open(2, 'home');
  await open(2);
  assert.equal(await b.closed, 4001);
  assert.equal(app.town.size, 2);
});

test('hidden players cannot write, and a report shows what was said', async () => {
  const { game, open, befriend } = await setup();
  const [a, b, c] = [await open(1), await open(2), await open(3)];
  const at = (await a.next('join')).person.id;
  befriend(a.player, b.player);
  for (let i = 1; i <= 7; i++) {
    b.chat(`bad ${i}`);
    await a.next('chat'); // one after the other: the clock of this test only moves when somebody writes
  }
  c.chat('something nice');
  await a.next('chat');
  a.send({ t: 'report', id: at });
  await a.next('welcome');
  b.chat('are you there');
  await c.next('chat');
  await b.next('leave');
  const admin = new Admin(game);
  const { reports } = admin.player(b.player) as unknown as { reports: { said: string }[] };
  assert.equal(reports[0]!.said, 'bad 3\nbad 4\nbad 5\nbad 6\nbad 7');
  assert.equal(a.heard.some((m) => m.t === 'chat'), false);
  game.db.prepare('DELETE FROM reports').run();
  assert.equal(game.db.prepare('SELECT count(*) AS n FROM reported_words').get()!.n, 0, 'gone with the report');
});
