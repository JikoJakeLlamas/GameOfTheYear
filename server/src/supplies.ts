import { catalog, type Game, GameError } from './game.ts';

export type SuppliesCatalog = {
  fertilizer: { item: string; left: number }; // the part of the waiting time that is left after using it
  sprinkler: { decor: string; growth: number }; // for crops planted on the eight tiles around it
  basket: { item: string }; // harvests the same crop from the eight tiles around as well
};

/** What the General Store sells for the field. */
export class Supplies {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
  }

  /** How fast something grows when it is planted here now. */
  growthAt(playerId: number, x: number, y: number) {
    const { decor, growth } = catalog.supplies.sprinkler;
    const near = this.game.db.prepare('SELECT 1 FROM decor WHERE player_id = ? AND kind = ? AND abs(x - ?) <= 1 AND abs(y - ?) <= 1').get(playerId, decor, x, y);
    return near ? growth : 1;
  }

  hasBasket(playerId: number) {
    return Boolean(this.game.db.prepare('SELECT 1 FROM inventory WHERE player_id = ? AND item = ? AND qty > 0').get(playerId, catalog.supplies.basket.item));
  }

  /** Once for each crop. */
  fertilize(playerId: number, x: number, y: number) {
    const { item, left } = catalog.supplies.fertilizer;
    const row = this.game.db.prepare('SELECT crop, ready_at, fertilized FROM plantings WHERE player_id = ? AND x = ? AND y = ?').get(playerId, x, y);
    if (!row) throw new GameError(409, 'nothing_planted');
    if (row.fertilized) throw new GameError(409, 'already_fertilized');
    const wait = Number(row.ready_at) - this.game.now();
    if (wait <= 0) throw new GameError(409, 'already_ripe');
    this.game.takeItem(playerId, item, 1);
    const saved = Math.floor(wait * (1 - left));
    this.game.db.prepare('UPDATE plantings SET ready_at = ready_at - ?, fertilized = 1 WHERE player_id = ? AND x = ? AND y = ?').run(saved, playerId, x, y);
    return { crop: row.crop, savedMs: saved };
  }
}
