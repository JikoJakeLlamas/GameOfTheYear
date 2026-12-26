import { catalog, type Game } from './game.ts';

export type PartyCatalog = {
  games: Record<string, { name: string; seconds: number; things: number; hopSeconds?: number }>; // hopSeconds: how often they run somewhere else
  atLeast: number; // players on the farm
  reach: number; // how close a player has to be, in tiles
  coins: number; // for everyone who caught something, when the team got them all
  some: number; // the same when time ran out
  best: number; // more for whoever caught the most
  paidPerDay: number; // games that pay, for each player
};

export const PARTY_SCHEMA = `
CREATE TABLE IF NOT EXISTS party_days (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  day INTEGER NOT NULL,
  games INTEGER NOT NULL
) STRICT;`;

/** What the game needs to know about someone who plays. */
export type Guest = { player: number; id: number; name: string; x: number; z: number };
type Spot = { x: number; z: number };
type Thing = Spot & { n: number; from: Spot }; // from: where it was before it ran
export type Party = { kind: string; host: number; endsAt: number; hopAt: number; things: Map<number, Thing>; caught: Map<number, { name: string; count: number }> };

const NEAR = 11; // tiles around the players where things hide
const HOP = 4;
const APART = 2.5; // from the players when it begins

/** How far someone is from the way between two spots: on the screen a chick may still be running there. */
function offLine(who: Spot, from: Spot, to: Spot) {
  const [x, z] = [to.x - from.x, to.z - from.z];
  const part = x || z ? Math.min(1, Math.max(0, ((who.x - from.x) * x + (who.z - from.z) * z) / (x * x + z * z))) : 0;
  return Math.hypot(from.x + x * part - who.x, from.z + z * part - who.z);
}

/** Short games for everyone who is on the same farm: catching chicks that ran away, and looking for eggs. The team wins together. */
export class Parties {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.beforeDelete.push((id) => void game.db.prepare('DELETE FROM party_days WHERE player_id = ?').run(id));
  }

  start(kind: string, host: number, guests: Guest[]): Party | null {
    const rules = Object.hasOwn(catalog.party.games, kind) ? catalog.party.games[kind]! : undefined;
    if (!rules) return null;
    const middle = { x: guests.reduce((n, g) => n + g.x, 0) / guests.length, z: guests.reduce((n, g) => n + g.z, 0) / guests.length };
    const now = this.game.now();
    const party: Party = { kind, host, endsAt: now + rules.seconds * 1000, hopAt: now + (rules.hopSeconds ?? rules.seconds) * 1000, things: new Map(), caught: new Map() };
    const open = this.openTiles(host);
    // Not at anyone's feet, or it would be caught before they saw it.
    const free = (x: number, y: number) => open(x, y) && guests.every((g) => Math.hypot(x + 0.5 - g.x, y + 0.5 - g.z) > APART);
    for (let n = 1; n <= rules.things; n++) {
      const at = this.pick(free, party, middle, NEAR);
      if (at) party.things.set(n, { n, ...at, from: at });
    }
    return party.things.size ? party : null;
  }

  /** What is still out there, and for how long. */
  view(party: Party) {
    return { t: 'party', kind: party.kind, left: Math.max(0, party.endsAt - this.game.now()), total: catalog.party.games[party.kind]!.things, things: this.list([...party.things.values()]) };
  }

  /** True when this player was close enough to one that nobody had yet. */
  catch(party: Party, guest: Guest, n: unknown) {
    const thing = typeof n === 'number' ? party.things.get(n) : undefined;
    if (!thing || offLine(guest, thing.from, thing) > catalog.party.reach) return false;
    party.things.delete(thing.n);
    party.caught.set(guest.player, { name: guest.name, count: (party.caught.get(guest.player)?.count ?? 0) + 1 });
    return true;
  }

  /** The ones that ran somewhere else just now, or null when they stay. */
  hop(party: Party) {
    const { hopSeconds } = catalog.party.games[party.kind]!;
    if (!hopSeconds || this.game.now() < party.hopAt) return null;
    party.hopAt = this.game.now() + hopSeconds * 1000;
    const free = this.openTiles(party.host);
    for (const thing of party.things.values()) Object.assign(thing, { from: { x: thing.x, z: thing.z } }, this.pick(free, party, thing, HOP) ?? {});
    return this.list([...party.things.values()]);
  }

  isOver(party: Party) {
    return !party.things.size || this.game.now() >= party.endsAt;
  }

  /** Pays everyone who helped, a few times a day. Returns what each of them gets, by player. */
  finish(party: Party) {
    const { coins, some, best, paidPerDay } = catalog.party;
    const all = !party.things.size;
    const most = Math.max(0, ...[...party.caught.values()].map((c) => c.count));
    const today = this.game.dayStart();
    const { db } = this.game;
    return this.game.transaction(() => {
      const paid = new Map<number, number>();
      for (const [player, { count }] of party.caught) {
        const row = db.prepare('SELECT day, games FROM party_days WHERE player_id = ?').get(player);
        const before = row?.day === today ? Number(row.games) : 0;
        if (before >= paidPerDay || !db.prepare('SELECT 1 FROM players WHERE id = ?').get(player)) continue;
        const pay = (all ? coins : some) + (count === most ? best : 0);
        db.prepare('INSERT OR REPLACE INTO party_days (player_id, day, games) VALUES (?, ?, ?)').run(player, today, before + 1);
        db.prepare('UPDATE players SET coins = coins + ?, rev = rev + 1 WHERE id = ?').run(pay, player);
        paid.set(player, pay);
      }
      return { all, paid, scores: [...party.caught.values()].sort((a, b) => b.count - a.count) };
    });
  }

  private list(things: Thing[]) {
    return things.map(({ n, x, z }) => [n, x, z]);
  }

  /** Whether something can be on this tile: no building, tree or decoration in the way. */
  private openTiles(host: number) {
    const taken = new Set(this.game.db.prepare('SELECT x, y FROM decor WHERE player_id = ?1 UNION ALL SELECT x, y FROM trees WHERE player_id = ?1').all(host).map((t) => `${t.x} ${t.y}`));
    return (x: number, y: number) => !taken.has(`${x} ${y}`) && this.game.layout.isOpen(host, x, y);
  }

  private pick(free: (x: number, y: number) => boolean, party: Party, middle: { x: number; z: number }, reach: number) {
    for (let i = 0; i < 40; i++) {
      const x = Math.floor(middle.x + (Math.random() * 2 - 1) * reach);
      const y = Math.floor(middle.z + (Math.random() * 2 - 1) * reach);
      if (free(x, y) && ![...party.things.values()].some((t) => t.x === x + 0.5 && t.z === y + 0.5)) return { x: x + 0.5, z: y + 0.5 };
    }
    return null;
  }
}
