import { catalog, type Game, GameError, type Params } from './game.ts';

/** price, wood and minutes are for building it from the size before. */
export type HomeTier = { name: string; moreSleep: number; price: number; wood: number; minutes: number };

export const HOME_SCHEMA = `
CREATE TABLE IF NOT EXISTS houses ( -- only those that were made bigger
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  tier INTEGER NOT NULL,   -- what it is, or will be once the builders are done
  done_at INTEGER NOT NULL
) STRICT;`;

/** A house grows in steps. The old one can be used until the builders are done. */
export class Homes {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.grow_house = (id, p) => this.grow(id, p);
  }

  view(playerId: number) {
    const row = this.game.db.prepare('SELECT tier, done_at FROM houses WHERE player_id = ?').get(playerId);
    if (!row) return { tier: 1, doneAt: null };
    const building = Number(row.done_at) > this.game.now();
    return { tier: Number(row.tier) - (building ? 1 : 0), doneAt: building ? Number(row.done_at) : null };
  }

  /** The door stays in the middle of the south wall. What stood in a smaller room still fits. */
  room(playerId: number) {
    const { w, h, door, perTier } = catalog.room;
    const more = this.view(playerId).tier - 1;
    return { w: w + perTier.w * more, h: h + perTier.h * more, door: { x: door.x + (perTier.w / 2) * more, w: door.w } };
  }

  sleepEnergy(playerId: number) {
    return catalog.room.sleep.energy + catalog.house.tiers[this.view(playerId).tier - 1]!.moreSleep;
  }

  /** Names the size it wants, so pressing twice never buys two. */
  private grow(playerId: number, p: Params) {
    const { tier, doneAt } = this.view(playerId);
    if (doneAt) throw new GameError(409, 'still_building');
    const next = catalog.house.tiers[tier];
    if (!next) throw new GameError(409, 'biggest_house');
    if (p.tier !== tier + 1) throw new GameError(409, 'bad_request');
    this.game.takeItem(playerId, 'wood', next.wood);
    this.game.pay(playerId, next.price);
    this.game.db.prepare('INSERT OR REPLACE INTO houses (player_id, tier, done_at) VALUES (?, ?, ?)').run(playerId, tier + 1, this.game.now() + next.minutes * 60_000);
    return { tier: tier + 1, coins: -next.price };
  }
}
