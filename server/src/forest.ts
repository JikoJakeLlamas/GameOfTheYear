import { catalog, type Game, GameError, type Params } from './game.ts';

export type ForestCatalog = {
  regrowSeconds: number;
  kinds: Record<string, { item: string; qty: number }>;
  /** Tiles of the forest. A spot is known by its place in this list, so only add at the end. */
  spots: { x: number; y: number; kind: string }[];
};

export const FOREST_SCHEMA = `
CREATE TABLE IF NOT EXISTS forest_spots (
  player_id INTEGER NOT NULL REFERENCES players(id),
  spot INTEGER NOT NULL,
  ready_at INTEGER NOT NULL,
  PRIMARY KEY (player_id, spot)
) STRICT;`;

/** Things to gather. Everyone finds their own, so nobody comes too late. */
export class Forest {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.gather = (id, p) => this.gather(id, p.spot);
  }

  /** When each spot has something again. 0 for one that was never picked. */
  view(playerId: number): number[] {
    const ready = catalog.forest.spots.map(() => 0);
    for (const row of this.game.db.prepare('SELECT spot, ready_at FROM forest_spots WHERE player_id = ?').all(playerId))
      if (Number(row.spot) < ready.length) ready[Number(row.spot)] = Number(row.ready_at);
    return ready;
  }

  private gather(playerId: number, spot: Params[string]) {
    const { spots, kinds, regrowSeconds } = catalog.forest;
    if (!Number.isInteger(spot) || !spots[spot as number]) throw new GameError(400, 'unknown_spot');
    if (this.view(playerId)[spot as number]! > this.game.now()) throw new GameError(409, 'not_grown_back');
    const { item, qty } = kinds[spots[spot as number]!.kind]!;
    this.game.db.prepare('INSERT OR REPLACE INTO forest_spots (player_id, spot, ready_at) VALUES (?, ?, ?)').run(playerId, spot as number, this.game.now() + regrowSeconds * 1000);
    this.game.addItem(playerId, item, qty);
    return { item, qty };
  }
}
