import type { IncomingMessage } from 'node:http';
import type { Duplex } from 'node:stream';
import { WebSocket, WebSocketServer } from 'ws';
import { clean, Manners } from './chat.ts';
import type { Friends } from './friends.ts';
import type { FieldNews } from './barangay.ts';
import { catalog, type Game, GameError } from './game.ts';
import type { Vehicle } from './garage.ts';
import type { SeenPet } from './pets.ts';

/** Room for one copy of the town or of the barangay farm. When all are full, the next player opens a new copy. */
export const CAPACITY = 16;
const WIDTH = 54; // keep in step with REGION in client/scripts/town_scenery.gd. The barangay farm is smaller.
const DEPTH = 45;
const TICK_MS = 200;
const CHECK_MS = 5000;
const SAY_EVERY_MS = 1200;
const EMOTE_EVERY_MS = 400;
const VISIT_EVERY_MS = 1000;
const MESSAGES_PER_CHECK = 100; // the game sends about 25
const HEARD = 30; // lines each player's copy of the chat remembers, for reports
const REPORTED = 5;
const MAX_WAITING_BYTES = 256 * 1024;
/** Close codes the client knows. */
const ELSEWHERE = 4001;
const SIGNED_OUT = 4003;

/** At home a player is alone, and only hears private messages and news. */
export type Spot = 'town' | 'barangay' | 'home';
type Room = Set<Person>;
type Person = {
  spot: Spot;
  id: number; // new for each visit, so real player ids stay private
  player: number;
  token: string;
  name: string;
  title: string; // under the name, or empty
  avatar: Record<string, string>;
  ride: Vehicle | null;
  pet: SeenPet | null;
  x: number;
  z: number;
  stays: string; // the move they hold, such as sitting, or empty
  socket: WebSocket;
  room: Room;
  moved: boolean;
  alive: boolean;
  messages: number;
  saidAt: number;
  emotedAt: number;
  visitedAt: number;
  heard: { player: number; text: string }[];
};

/**
 * The shared town, and the barangay farm next to it: who is there, where they stand and which ready-made greeting they say.
 * Visits and greetings count towards quests. Nothing else here touches coins or items.
 * What players write goes through clean() and Manners, and is passed on without being kept, except for the last lines of someone who is reported.
 */
export class Town {
  private game: Game;
  private friends: Friends;
  private sockets = new WebSocketServer({ noServer: true, maxPayload: 512, perMessageDeflate: false });
  private rooms: Room[] = [];
  private byPlayer = new Map<number, Person>();
  private manners: Manners;
  private nextId = 1;
  private timers: NodeJS.Timeout[];

  constructor(game: Game, friends: Friends) {
    this.game = game;
    this.friends = friends;
    this.manners = new Manners(game.now);
    this.timers = [setInterval(() => this.tick(), TICK_MS), setInterval(() => this.check(), CHECK_MS)];
    for (const t of this.timers) t.unref();
  }

  get size() {
    return [...this.byPlayer.values()].filter((p) => p.spot !== 'home').length;
  }

  has(playerId: number) {
    return this.byPlayer.get(playerId)?.spot === 'town';
  }

  /** Shows a new friend request at once if that player is in town. Otherwise the next check-in brings it. */
  tellAsked(playerId: number | undefined) {
    const person = playerId !== undefined && this.byPlayer.get(playerId);
    if (person) this.send(person, { t: 'requests', count: this.friends.waiting(person.player) });
  }

  /** The same for a gift. */
  tellGift(playerId: number) {
    const person = this.byPlayer.get(playerId);
    if (person) this.send(person, { t: 'gifts', count: this.game.giftsWaiting(playerId) });
  }

  /** A tile of the barangay farm changed. There is only one field, so everyone there hears it. */
  tellField(news: FieldNews) {
    for (const person of this.byPlayer.values()) if (person.spot === 'barangay') this.send(person, { t: 'field', ...news });
  }

  /** Shows everyone the new name, clothes or vehicle of a player who is in town. */
  refresh(playerId: number) {
    const person = this.byPlayer.get(playerId);
    if (!person) return;
    const { name, avatar, ride } = this.game.state(playerId);
    if (JSON.stringify(ride) !== JSON.stringify(person.ride)) {
      person.ride = ride;
      for (const other of this.others(person)) this.send(other, { t: 'ride', id: person.id, ride });
    }
    const pet = this.game.pets.along(playerId);
    if (JSON.stringify(pet) !== JSON.stringify(person.pet)) {
      person.pet = pet;
      for (const other of this.others(person)) this.send(other, { t: 'pet', id: person.id, pet });
    }
    const title = this.game.album.worn(playerId);
    if (name === person.name && title === person.title && JSON.stringify(avatar) === JSON.stringify(person.avatar)) return;
    person.name = name;
    person.title = title;
    person.avatar = avatar;
    this.reenter(person);
  }

  close() {
    for (const t of this.timers) clearInterval(t);
    for (const p of this.byPlayer.values()) p.socket.terminate();
  }

  /** Throws when the token is not valid, before the connection is accepted. */
  connect(req: IncomingMessage, socket: Duplex, head: Buffer, token: string, spot: Spot) {
    const player = this.game.authenticate(token);
    this.sockets.handleUpgrade(req, socket, head, (ws) => {
      ws.on('error', () => ws.terminate());
      const other = this.byPlayer.get(player);
      if (spot === 'home' && other) return ws.close(ELSEWHERE); // their other device goes on, and this one asks again later
      if (other) {
        this.remove(other);
        other.socket.close(ELSEWHERE);
      }
      const { name, avatar, ride } = this.game.state(player);
      const person: Person = {
        spot, id: this.nextId++, player, token, name, title: this.game.album.worn(player), avatar, ride, pet: this.game.pets.along(player), x: WIDTH / 2, z: DEPTH - 4, stays: '',
        socket: ws, room: new Set(), moved: false, alive: true, messages: 0, saidAt: 0, emotedAt: 0, visitedAt: 0, heard: [],
      };
      this.enter(person);
      if (spot === 'town') this.quest(person, 'visit');
      ws.on('pong', () => (person.alive = true));
      ws.on('close', () => this.remove(person));
      ws.on('message', (data) => {
        if (this.byPlayer.get(player) !== person) return;
        if (++person.messages > MESSAGES_PER_CHECK) return ws.terminate();
        try {
          this.receive(person, JSON.parse(String(data)));
        } catch (e) {
          if (!(e instanceof SyntaxError)) console.error('Town message failed:', e);
          ws.terminate();
        }
      });
    });
  }

  private enter(person: Person) {
    let room = this.rooms.find((r) => r.size < CAPACITY && [...r][0]!.spot === person.spot);
    if (person.spot === 'home') room = new Set();
    else if (!room) this.rooms.push((room = new Set()));
    person.room = room;
    room.add(person);
    this.byPlayer.set(person.player, person);
    this.welcome(person);
    for (const other of this.others(person)) this.send(other, { t: 'join', person: this.card(person) });
  }

  private remove(person: Person) {
    if (this.byPlayer.get(person.player) !== person) return;
    this.byPlayer.delete(person.player);
    for (const other of this.others(person)) this.send(other, { t: 'leave', id: person.id });
    person.room.delete(person);
    if (!person.room.size && this.rooms.includes(person.room)) this.rooms.splice(this.rooms.indexOf(person.room), 1);
  }

  private welcome(person: Person) {
    const { n } = this.game.db.prepare('SELECT count(*) AS n FROM hidden_players WHERE player_id = ?').get(person.player)!;
    this.send(person, { t: 'welcome', you: person.id, hidden: Number(n), people: this.others(person).map((p) => this.card(p)) });
  }

  private card(p: Person) {
    return { id: p.id, name: p.name, title: p.title, avatar: p.avatar, ride: p.ride, pet: p.pet, x: p.x, z: p.z, stays: p.stays };
  }

  /** Everyone else in the same copy of the town, except where one of the two hid the other. */
  private others(person: Person) {
    const hidden = new Set(
      this.game.db
        .prepare('SELECT hidden_id AS id FROM hidden_players WHERE player_id = ? UNION SELECT player_id FROM hidden_players WHERE hidden_id = ?')
        .all(person.player, person.player)
        .map((r) => Number(r.id)),
    );
    return [...person.room].filter((p) => p !== person && !hidden.has(p.player));
  }

  private receive(person: Person, message: unknown) {
    if (!message || typeof message !== 'object') return;
    const m = message as Record<string, unknown>;
    if (m.t === 'chat') return this.chat(person, m);
    if (person.spot === 'home') return;
    if (m.t === 'move') {
      if (!Number.isFinite(m.x) || !Number.isFinite(m.z)) return;
      const x = Math.round(Math.min(WIDTH, Math.max(0, Number(m.x))) * 100) / 100;
      const z = Math.round(Math.min(DEPTH, Math.max(0, Number(m.z))) * 100) / 100;
      if (x === person.x && z === person.z) return;
      person.x = x;
      person.z = z;
      person.stays = '';
      person.moved = true;
    } else if (m.t === 'say') {
      const now = performance.now();
      if (typeof m.what !== 'string' || !Object.hasOwn(catalog.greetings, m.what) || (person.saidAt && now - person.saidAt < SAY_EVERY_MS)) return;
      person.saidAt = now;
      for (const p of [person, ...this.others(person)]) this.send(p, { t: 'say', id: person.id, what: m.what });
      this.quest(person, 'greet');
    } else if (m.t === 'emote') {
      const now = performance.now();
      if (typeof m.what !== 'string' || !Object.hasOwn(catalog.moves, m.what) || (person.emotedAt && now - person.emotedAt < EMOTE_EVERY_MS)) return;
      person.emotedAt = now;
      person.stays = catalog.moves[m.what]!.stays ? m.what : '';
      for (const p of this.others(person)) {
        // The last steps go first, or they would end the move again.
        if (person.moved) this.send(p, { t: 'moves', list: [[person.id, person.x, person.z]] });
        this.send(p, { t: 'emote', id: person.id, what: m.what });
      }
      person.moved = false;
    } else if (m.t === 'visit') {
      const now = performance.now();
      if (person.visitedAt && now - person.visitedAt < VISIT_EVERY_MS) return;
      person.visitedAt = now;
      const owner = this.others(person).find((p) => p.id === m.id);
      this.send(person, { t: 'farm', farm: owner ? this.game.ranks.visit(person.player, owner.player, this.friends.areFriends(person.player, owner.player)) : null });
    } else if (m.t === 'friend') {
      const other = this.others(person).find((p) => p.id === m.id);
      if (!other) return;
      try {
        const { status, asked } = this.friends.ask(person.player, other.player);
        this.send(person, { t: 'friend', status });
        this.tellAsked(asked);
      } catch (e) {
        if (!(e instanceof GameError)) throw e;
        this.send(person, { t: 'friend', status: e.code });
      }
    } else if (m.t === 'hide' || m.t === 'report') {
      const target = this.others(person).find((p) => p.id === m.id);
      if (!target) return;
      if (m.t === 'report') {
        this.game.db
          .prepare('INSERT INTO reports (reporter_id, player_id, name, at) VALUES (?, ?, ?, ?) ON CONFLICT DO UPDATE SET name = excluded.name, at = excluded.at')
          .run(person.player, target.player, target.name, this.game.now());
        const said = person.heard.filter((h) => h.player === target.player).slice(-REPORTED).map((h) => h.text).join('\n');
        if (said)
          this.game.db
            .prepare('INSERT INTO reported_words (reporter_id, player_id, said) VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET said = excluded.said')
            .run(person.player, target.player, said);
      }
      this.game.db.prepare('INSERT OR IGNORE INTO hidden_players (player_id, hidden_id) VALUES (?, ?)').run(person.player, target.player);
      this.friends.forget(person.player, target.player);
      this.send(target, { t: 'leave', id: person.id });
      this.welcome(person);
    } else if (m.t === 'unhide') {
      this.game.db.prepare('DELETE FROM hidden_players WHERE player_id = ?').run(person.player);
      this.reenter(person);
    }
  }

  /** To everyone here, or with `to` (someone here) or `friend` (a friendship) to one player only. */
  private chat(person: Person, m: Record<string, unknown>) {
    if (typeof m.text !== 'string') return;
    const text = clean(m.text);
    if (!text) return;
    const no = (why: string) => this.send(person, { t: 'chat_no', why });
    const secret = m.to !== undefined || m.friend !== undefined;
    if (!secret && person.spot === 'home') return no('alone');
    let to: Person | undefined;
    if (secret) {
      const friend = m.friend === undefined ? undefined : this.friends.of(person.player).find((f) => f.id === m.friend);
      to = friend ? this.byPlayer.get(friend.player) : this.others(person).find((p) => p.id === m.to);
      if (!to) return no(m.friend === undefined ? 'gone' : friend ? 'offline' : 'not_friends');
    }
    const refused = this.manners.refuses(person.player, text);
    if (refused) return no(refused);
    this.manners.said(person.player, text);
    for (const p of to ? [person, to] : [person, ...this.others(person)]) {
      const mine = p === person;
      const other = mine ? to : person;
      if (!mine) p.heard = [...p.heard, { player: person.player, text }].slice(-HEARD);
      this.send(p, {
        t: 'chat', id: mine || p.room === person.room ? person.id : 0, name: person.name, text, mine, secret,
        // Where an answer goes.
        ...(secret ? { with: other!.name, to: p.room === other!.room ? other!.id : 0, friend: this.friends.between(p.player, other!.player) } : {}),
      });
    }
  }

  /** Tells the game to reload its state when this counted towards a quest. */
  private quest(person: Person, event: string) {
    const finished = this.game.recordQuest(person.player, event);
    if (finished) this.send(person, { t: 'quests', finished });
  }

  private reenter(person: Person) {
    this.remove(person);
    person.id = this.nextId++;
    this.enter(person);
  }

  private tick() {
    for (const room of this.rooms) {
      const moved = [...room].filter((p) => p.moved);
      if (!moved.length) continue;
      for (const person of room) {
        const visible = new Set(this.others(person));
        const list = moved.filter((p) => visible.has(p)).map((p) => [p.id, p.x, p.z]);
        if (list.length) this.send(person, { t: 'moves', list });
      }
      for (const p of moved) p.moved = false;
    }
  }

  /** Drops lost connections and players who signed out, were suspended or were erased. Picks up new names and clothes. */
  private check() {
    for (const person of [...this.byPlayer.values()]) {
      person.messages = 0;
      if (!person.alive) {
        person.socket.terminate();
        this.remove(person);
        continue;
      }
      person.alive = false;
      person.socket.ping();
      try {
        if (this.game.authenticate(person.token) !== person.player) throw new GameError(401, 'unauthorized');
        this.refresh(person.player);
      } catch (e) {
        if (!(e instanceof GameError)) console.error(e);
        this.remove(person);
        person.socket.close(SIGNED_OUT);
      }
    }
  }

  private send(person: Person, message: object) {
    if (person.socket.readyState !== WebSocket.OPEN) return;
    if (person.socket.bufferedAmount > MAX_WAITING_BYTES) person.socket.terminate();
    else person.socket.send(JSON.stringify(message));
  }
}
