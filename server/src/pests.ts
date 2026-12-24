import { catalog, type Game, GameError, type Params } from './game.ts';

export type PestCatalog = {
  chance: number; // for each crop that is planted
  most: number; // so many crops at once
  leaves: number; // the part of the harvest that is left when nobody chases them away
  scarecrow: { decor: string; reach: number }; // keeps them away from crops planted this near
  spray: string; // clears the whole field, also of those still on their way
  kinds: string[];
};

/** Bugs settle on a growing crop now and then. They never kill it, and chasing them away in time costs nothing. */
export class Pests {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.shoo = (id, p) => this.shoo(id, p);
    game.moreActions.spray = (id) => this.spray(id);
  }

  /** Settled when a crop is planted, like the time it is ripe. Newcomers are left in peace. */
  plan(playerId: number, x: number, y: number) {
    const { chance, most, scarecrow, kinds } = catalog.pests;
    const { db, now, random } = this.game;
    if (random() >= chance || !this.game.guideDone(playerId)) return;
    if (db.prepare('SELECT 1 FROM decor WHERE player_id = ? AND kind = ? AND abs(x - ?) <= ? AND abs(y - ?) <= ?').get(playerId, scarecrow.decor, x, scarecrow.reach, y, scarecrow.reach)) return;
    const { n } = db.prepare('SELECT count(*) AS n FROM plantings WHERE player_id = ? AND pest IS NOT NULL').get(playerId)!;
    if (Number(n) >= most) return;
    const at = 'player_id = ? AND x = ? AND y = ?';
    const { ready_at: readyAt } = db.prepare(`SELECT ready_at FROM plantings WHERE ${at}`).get(playerId, x, y)!;
    const comes = Math.round(now() + (Number(readyAt) - now()) * (0.3 + 0.5 * random()));
    db.prepare(`UPDATE plantings SET pest = ?, pest_at = ? WHERE ${at}`).run(kinds[Math.floor(random() * kinds.length)]!, comes, playerId, x, y);
  }

  /** Bugs that would come after the crop is ripe never do. */
  isThere(planting: { pest?: unknown; pest_at?: unknown; ready_at?: unknown }) {
    return planting.pest !== null && Number(planting.pest_at) <= this.game.now() && Number(planting.pest_at) < Number(planting.ready_at);
  }

  clear(playerId: number, x: number, y: number, reach = 0) {
    this.game.db.prepare('UPDATE plantings SET pest = NULL, pest_at = NULL WHERE player_id = ? AND abs(x - ?) <= ? AND abs(y - ?) <= ?').run(playerId, x, reach, y, reach);
  }

  private shoo(playerId: number, { x, y }: Params) {
    if (!Number.isInteger(x) || !Number.isInteger(y)) throw new GameError(400, 'bad_tile');
    const row = this.game.db.prepare('SELECT pest, pest_at, ready_at FROM plantings WHERE player_id = ? AND x = ? AND y = ?').get(playerId, x as number, y as number);
    if (!row || !this.isThere(row)) throw new GameError(409, 'no_pests');
    this.clear(playerId, x as number, y as number);
    return { pest: row.pest };
  }

  private spray(playerId: number) {
    const there = this.game.db.prepare('SELECT pest, pest_at, ready_at FROM plantings WHERE player_id = ?').all(playerId).filter((row) => this.isThere(row)).length;
    if (!there) throw new GameError(409, 'no_pests');
    this.game.takeItem(playerId, catalog.pests.spray, 1);
    this.game.db.prepare('UPDATE plantings SET pest = NULL, pest_at = NULL WHERE player_id = ?').run(playerId);
    return { cleared: there };
  }
}
