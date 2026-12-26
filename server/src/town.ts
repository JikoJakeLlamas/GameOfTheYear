import type { IncomingMessage } from 'node:http';
import type { Duplex } from 'node:stream';
import { WebSocket, WebSocketServer } from 'ws';
import { clean, Manners } from './chat.ts';
import type { Friends } from './friends.ts';
import type { FieldNews } from './barangay.ts';
import { catalog, type Game, GameError } from './game.ts';
import type { Vehicle } from './garage.ts';
import { type Guest, Parties, type Party } from './parties.ts';
import type { SeenPet } from './pets.ts';

/** Where visitors come in, until they say where they are. */
const GATE = { x: 10.5, z: 20.5 };
/** Room for one copy of the town or of the barangay farm. When all are full, the next player opens a new copy. */
export const CAPACITY = 16;
const WIDTH = 54; // keep in step with REGION in client/scripts/town_scenery.gd. The barangay farm is smaller.
const DEPTH = 45;
const TICK_MS = 200;
const CHECK_MS = 5000;
const SAY_EVERY_MS = 1200;
const EMOTE_EVERY_MS = 400;
const VISIT_EVERY_MS = 1000;
const INVITE_EVERY_MS = 4000;
const GAME_EVERY_MS = 3000; // between two games on a farm
const LOOK_EVERY_MS = 1000; // at what changed on a farm that has visitors
/** What the others see someone do on a farm. */
const WORK = ['sow', 'pull'];
const MESSAGES_PER_CHECK = 100; // the game sends about 25
const HEARD = 30; // lines each player's copy of the chat remembers, for reports
const REPORTED = 5;
const MAX_WAITING_BYTES = 256 * 1024;
/** Close codes the client knows. */
const ELSEWHERE = 4001;
const SIGNED_OUT = 4003;

/** 'home' is a player's own farm, where friends may visit, and 'visit' is the farm this player looked at last. Whoever is not outside there is alone, and only hears private messages and news. */
export type Spot = 'town' | 'barangay' | 'home' | 'visit';
type Room = Set<Person>;
type Person = {
  spot: Spot;
  host: number; // whose farm this is, or 0 in town
  out: boolean; // where the others can see them. Someone at home may be in the house or in the forest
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
  invitedAt: number;
  seenRev: number; // how the farm was when they last saw it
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
  private farms = new Map<number, { room: Room; party: Party | null; partyAt: number }>(); // by owner, while somebody is there
  private parties: Parties;
  private lookedAt = 0;
  private byPlayer = new Map<number, Person>();
  private manners: Manners;
  private nextId = 1;
  private timers: NodeJS.Timeout[];

  constructor(game: Game, friends: Friends) {
    this.game = game;
    this.friends = friends;
    this.manners = new Manners(game.now);
    this.parties = new Parties(game);
    this.timers = [setInterval(() => this.tick(), TICK_MS), setInterval(() => this.check(), CHECK_MS)];
    for (const t of this.timers) t.unref();
  }

  get size() {
    return [...this.byPlayer.values()].filter((p) => !p.host).length;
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

  /** Somebody did something on this farm for its owner, whose game shows it at once. */
  tellOwner(owner: number | undefined) {
    const person = owner !== undefined && this.byPlayer.get(owner);
    if (person) this.send(person, { t: 'changed' });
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
    const host = spot === 'home' ? player : spot === 'visit' ? this.game.ranks.visitedBy(player) : 0;
    if (host === undefined || (spot === 'visit' && !this.mayVisit(player, host))) throw new GameError(409, 'visit_again');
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
        spot, host, out: spot !== 'home', id: this.nextId++, player, token, name, title: this.game.album.worn(player), avatar, ride, pet: this.game.pets.along(player), x: host ? GATE.x : WIDTH / 2, z: host ? GATE.z : DEPTH - 4, stays: '',
        socket: ws, room: new Set(), moved: false, alive: true, messages: 0, saidAt: 0, emotedAt: 0, visitedAt: 0, invitedAt: 0, seenRev: host ? this.rev(host) : 0, heard: [],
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
    let room: Room | undefined;
    if (person.host) {
      const farm = person.out ? (this.farms.get(person.host) ?? { room: new Set(), party: null, partyAt: 0 }) : undefined;
      if (farm && (farm.room.size < CAPACITY || person.player === person.host)) {
        this.farms.set(person.host, farm);
        room = farm.room;
      } else room = new Set();
    } else {
      room = this.rooms.find((r) => r.size < CAPACITY && [...r][0]!.spot === person.spot);
      if (!room) this.rooms.push((room = new Set()));
    }
    person.room = room;
    room.add(person);
    this.byPlayer.set(person.player, person);
    this.welcome(person);
    for (const other of this.others(person)) this.send(other, { t: 'join', person: this.card(person) });
    const party = this.farmOf(person)?.party;
    if (party) this.send(person, this.parties.view(party));
  }

  /** The farm this person is outside on, together with whoever else is there. */
  private farmOf(person: Person) {
    const farm = this.farms.get(person.host);
    return farm?.room === person.room ? farm : undefined;
  }

  private rev(player: number) {
    return Number(this.game.db.prepare('SELECT rev FROM players WHERE id = ?').get(player)?.rev ?? 0);
  }

  private mayVisit(visitor: number, owner: number) {
    return !this.game.ranks.hiddenFrom(visitor).has(owner) && this.game.publicFarm(owner, this.friends.areFriends(visitor, owner)) !== null;
  }

  private remove(person: Person) {
    if (this.byPlayer.get(person.player) !== person) return;
    this.byPlayer.delete(person.player);
    for (const other of this.others(person)) this.send(other, { t: 'leave', id: person.id });
    person.room.delete(person);
    if (person.room.size) return;
    if (this.rooms.includes(person.room)) this.rooms.splice(this.rooms.indexOf(person.room), 1);
    if (this.farms.get(person.host)?.room === person.room) this.farms.delete(person.host);
  }

  private welcome(person: Person) {
    const { n } = this.game.db.prepare('SELECT count(*) AS n FROM hidden_players WHERE player_id = ?').get(person.player)!;
    this.send(person, { t: 'welcome', you: person.id, hidden: Number(n), people: this.others(person).map((p) => this.card(p)) });
  }

  private card(p: Person) {
    return { id: p.id, name: p.name, title: p.title, avatar: p.avatar, ride: p.ride, pet: p.pet, x: p.x, z: p.z, stays: p.stays, ...(p.host === p.player ? { home: true } : {}) };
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
    if (m.t === 'invite') return this.invite(person, m.friend);
    if (m.t === 'out') {
      if (!person.host || typeof m.on !== 'boolean') return;
      const [x, z] = this.inside(person, m) ?? [person.x, person.z];
      const same = m.on === person.out;
      Object.assign(person, same ? {} : { x, z, stays: '', out: m.on });
      if (!same) this.reenter(person);
      return;
    }
    if (!person.out) return;
    if (m.t === 'move') {
      const at = this.inside(person, m);
      if (!at) return;
      const [x, z] = at;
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
      if (!person.host) this.quest(person, 'greet');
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
    } else if (m.t === 'work') {
      if (person.host && WORK.includes(m.what as string)) for (const p of this.others(person)) this.send(p, { t: 'emote', id: person.id, what: m.what });
    } else if (m.t === 'game') {
      this.startGame(person, m.kind);
    } else if (m.t === 'catch') {
      const farm = this.farmOf(person);
      if (!farm?.party || !this.parties.catch(farm.party, this.guest(person), m.n)) return;
      for (const p of farm.room) this.send(p, { t: 'caught', n: m.n, id: person.id, name: person.name });
      if (this.parties.isOver(farm.party)) this.endGame(farm);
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

  /** Where they say they are, kept on the map. Undefined when it makes no sense. */
  private inside(person: Person, m: Record<string, unknown>): [number, number] | undefined {
    if (!Number.isFinite(m.x) || !Number.isFinite(m.z)) return;
    const { yard } = catalog.farm;
    const [least, wide, deep] = person.host ? [Math.min(yard.x, yard.y) - 3, 170, 170] : [0, WIDTH, DEPTH];
    const keep = (value: unknown, most: number) => Math.round(Math.min(most, Math.max(least, Number(value))) * 100) / 100;
    return [keep(m.x, wide), keep(m.z, deep)];
  }

  private guest(p: Person): Guest {
    return { player: p.player, id: p.id, name: p.name, x: p.x, z: p.z };
  }

  /** Asks a friend, wherever they are in the game, to come to this player's farm. */
  private invite(person: Person, friendship: unknown) {
    const now = performance.now();
    if (person.invitedAt && now - person.invitedAt < INVITE_EVERY_MS) return this.send(person, { t: 'invite', status: 'wait' });
    const friend = this.friends.of(person.player).find((f) => f.id === friendship);
    if (!friend) return this.send(person, { t: 'invite', status: 'not_friends' });
    if (!this.mayVisit(friend.player, person.player)) return this.send(person, { t: 'invite', status: 'closed' });
    const to = this.byPlayer.get(friend.player);
    if (!to) return this.send(person, { t: 'invite', status: 'offline' });
    person.invitedAt = now;
    this.send(to, { t: 'invited', name: person.name, friend: friendship });
    this.send(person, { t: 'invite', status: 'sent', name: friend.name });
  }

  private startGame(person: Person, kind: unknown) {
    const farm = this.farmOf(person);
    if (!farm || typeof kind !== 'string') return;
    const no = (why: string) => this.send(person, { t: 'party_no', why });
    if (farm.party) return no('playing');
    if (farm.room.size < catalog.party.atLeast) return no('alone');
    if (farm.partyAt && performance.now() - farm.partyAt < GAME_EVERY_MS) return no('wait');
    farm.party = this.parties.start(kind, person.host, [...farm.room].map((p) => this.guest(p)));
    if (!farm.party) return no('no_room');
    for (const p of farm.room) this.send(p, { ...this.parties.view(farm.party), by: person.name });
  }

  private endGame(farm: { room: Room; party: Party | null; partyAt: number }) {
    const { all, paid, scores } = this.parties.finish(farm.party!);
    farm.party = null;
    farm.partyAt = performance.now();
    for (const p of farm.room) this.send(p, { t: 'party_over', all, scores, coins: paid.get(p.player) ?? 0 });
  }

  /** Games go on, and visitors see what changed on the farm. */
  private tickFarms() {
    const look = performance.now() - this.lookedAt > LOOK_EVERY_MS;
    if (look) this.lookedAt = performance.now();
    for (const [host, farm] of [...this.farms]) {
      if (farm.party) {
        if (this.parties.isOver(farm.party)) this.endGame(farm);
        else {
          const list = this.parties.hop(farm.party);
          if (list) for (const p of farm.room) this.send(p, { t: 'hop', list });
        }
      }
      const visitors = [...farm.room].filter((p) => p.player !== host);
      if (!look || !visitors.length) continue;
      const rev = this.rev(host);
      for (const p of visitors) {
        if (p.seenRev === rev) continue;
        p.seenRev = rev;
        this.send(p, { t: 'farm_now', farm: this.mayVisit(p.player, host) ? this.game.ranks.visit(p.player, host, this.friends.areFriends(p.player, host)) : null });
      }
    }
  }

  /** To everyone here, or with `to` (someone here) or `friend` (a friendship) to one player only. */
  private chat(person: Person, m: Record<string, unknown>) {
    if (typeof m.text !== 'string') return;
    const text = clean(m.text);
    if (!text) return;
    const no = (why: string) => this.send(person, { t: 'chat_no', why });
    const secret = m.to !== undefined || m.friend !== undefined;
    if (!secret && person.host && !this.others(person).length) return no('alone');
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
    this.tickFarms();
    for (const room of [...this.rooms, ...[...this.farms.values()].map((f) => f.room)]) {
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
