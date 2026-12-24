import { catalog, type Game, GameError, type Params } from './game.ts';

export const WORKSHOP_SCHEMA = `
CREATE TABLE IF NOT EXISTS workshops (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  extra_spots INTEGER NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS recipes (
  player_id INTEGER NOT NULL REFERENCES players(id),
  item TEXT NOT NULL,
  PRIMARY KEY (player_id, item)
) STRICT;`;

/** What the Craft Shop sells: more spots to make things at once, and recipes. Both are kept for good. */
export class Workshop {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.buy_spot = (id, p) => this.buySpot(id, p);
    game.moreActions.buy_recipe = (id, p) => this.buyRecipe(id, p);
  }

  spots(playerId: number) {
    const row = this.game.db.prepare('SELECT extra_spots FROM workshops WHERE player_id = ?').get(playerId);
    return catalog.craft.spots + Number(row?.extra_spots ?? 0);
  }

  /** The bought ones. Recipes without a price are known to everyone. */
  recipes(playerId: number) {
    return this.game.db.prepare('SELECT item FROM recipes WHERE player_id = ? ORDER BY rowid').all(playerId).map((r) => String(r.item));
  }

  knows(playerId: number, item: string) {
    return !catalog.craft.recipes[item]!.price || this.recipes(playerId).includes(item);
  }

  /** Names the number of spots it wants, so pressing twice never buys two. */
  private buySpot(playerId: number, p: Params) {
    const { spots, spotPrices } = catalog.craft;
    const extra = this.spots(playerId) - spots;
    if (extra >= spotPrices.length) throw new GameError(409, 'no_more_spots');
    if (p.spots !== spots + extra + 1) throw new GameError(409, 'bad_request');
    const price = spotPrices[extra]!;
    this.game.pay(playerId, price);
    this.game.db.prepare('INSERT OR REPLACE INTO workshops (player_id, extra_spots) VALUES (?, ?)').run(playerId, extra + 1);
    return { spots: spots + extra + 1, coins: -price };
  }

  private buyRecipe(playerId: number, p: Params) {
    const { item } = p;
    const price = typeof item === 'string' && Object.hasOwn(catalog.craft.recipes, item) ? catalog.craft.recipes[item]!.price : undefined;
    if (!price) throw new GameError(400, 'unknown_recipe');
    if (this.knows(playerId, item as string)) throw new GameError(409, 'already_owned');
    this.game.pay(playerId, price);
    this.game.db.prepare('INSERT INTO recipes (player_id, item) VALUES (?, ?)').run(playerId, item as string);
    return { recipe: item, coins: -price };
  }
}
