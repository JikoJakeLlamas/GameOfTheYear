import { catalog, type Game, GameError, type Params } from './game.ts';

export type GreenhouseCatalog = {
  /** The Construction Company builds the first step, the next ones make it bigger. pots: how many it has then. */
  steps: { name: string; price: number; wood: number; pots: number }[];
  /** Only grow here. Neither weather nor bugs reach them. The price is for one pot. */
  plants: Record<string, { name: string; price: number; produce: string; yield: number; growSeconds: number }>;
};

export const GREENHOUSE_SCHEMA = `
CREATE TABLE IF NOT EXISTS greenhouses ( -- only those that were built
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  step INTEGER NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS pots ( -- only those with a plant
  player_id INTEGER NOT NULL REFERENCES players(id),
  pot INTEGER NOT NULL,
  plant TEXT NOT NULL,
  planted_at INTEGER NOT NULL,
  ready_at INTEGER NOT NULL,
  PRIMARY KEY (player_id, pot)
) STRICT;`;

/** A place for flowers and grapes. Pots are planted one by one or all together, and everything ripe is cut at once. */
export class Greenhouse {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.grow_greenhouse = (id, p) => this.improve(id, p);
    game.moreActions.fill_pots = (id, p) => this.fill(id, p);
    game.moreActions.cut_pots = (id) => this.cut(id);
  }

  /** The Construction Company built it. */
  open(playerId: number) {
    this.game.db.prepare('INSERT INTO greenhouses (player_id, step) VALUES (?, 1)').run(playerId);
  }

  /** 0 while there is none. */
  step(playerId: number) {
    return Number(this.game.db.prepare('SELECT step FROM greenhouses WHERE player_id = ?').get(playerId)?.step ?? 0);
  }

  view(playerId: number) {
    const pots = this.game.db.prepare('SELECT pot, plant, planted_at AS plantedAt, ready_at AS readyAt FROM pots WHERE player_id = ? ORDER BY pot').all(playerId);
    return { step: this.step(playerId), pots: pots.map((r) => ({ ...r })) };
  }

  /** Names the step it wants, so pressing twice never buys two. */
  private improve(playerId: number, p: Params) {
    const step = this.step(playerId) + 1;
    const next = catalog.greenhouse.steps[step - 1];
    if (step === 1) throw new GameError(409, 'not_built');
    if (!next) throw new GameError(409, 'best_already');
    if (p.step !== step) throw new GameError(409, 'bad_request');
    this.game.takeItem(playerId, 'wood', next.wood);
    this.game.pay(playerId, next.price);
    this.game.db.prepare('INSERT INTO greenhouses (player_id, step) VALUES (?, ?) ON CONFLICT DO UPDATE SET step = excluded.step').run(playerId, step);
    return { step, coins: -next.price };
  }

  /** pots: the numbers of empty pots that all get the same plant. */
  private fill(playerId: number, p: Params) {
    const plant = typeof p.plant === 'string' && Object.hasOwn(catalog.greenhouse.plants, p.plant) ? catalog.greenhouse.plants[p.plant] : undefined;
    if (!plant) throw new GameError(400, 'unknown_plant');
    const step = this.step(playerId);
    if (step === 0) throw new GameError(409, 'repair_greenhouse');
    const room = catalog.greenhouse.steps[step - 1]!.pots;
    const pots = p.pots as unknown;
    if (!Array.isArray(pots) || !pots.length || new Set(pots).size !== pots.length || !pots.every((n) => Number.isInteger(n) && n >= 0 && n < room)) throw new GameError(400, 'bad_request');
    const { db } = this.game;
    this.game.pay(playerId, plant.price * pots.length);
    const at = this.game.now();
    for (const pot of pots as number[]) {
      const { changes } = db.prepare('INSERT OR IGNORE INTO pots (player_id, pot, plant, planted_at, ready_at) VALUES (?, ?, ?, ?, ?)').run(playerId, pot, p.plant as string, at, at + plant.growSeconds * 1000);
      if (!changes) throw new GameError(409, 'pot_taken');
    }
    return { planted: p.plant, qty: pots.length, coins: -plant.price * pots.length };
  }

  private cut(playerId: number) {
    const cut = this.game.db.prepare('DELETE FROM pots WHERE player_id = ? AND ready_at <= ? RETURNING plant').all(playerId, this.game.now());
    if (!cut.length) throw new GameError(409, 'not_ready');
    const items: Record<string, number> = {};
    for (const { plant } of cut) {
      const { produce, yield: amount } = catalog.greenhouse.plants[String(plant)]!;
      items[produce] = (items[produce] ?? 0) + amount;
    }
    for (const [item, qty] of Object.entries(items)) this.game.addItem(playerId, item, qty);
    return { items, qty: Object.values(items).reduce((a, b) => a + b, 0) };
  }
}
