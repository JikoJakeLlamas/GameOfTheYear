import { catalog, type Game, GameError, hash, type Params } from './game.ts';

export type DeliveryCatalog = {
  onFoot: number; // how much a player can carry without a vehicle or a horse
  waitMinutes: number; // until the next order after a delivery
  skipMinutes: number; // and after turning one down
  /** One order of each is open at a time. pay: how many times what the Market pays. */
  jobs: { from: number; to: number; pay: number }[];
  places: Record<string, string[]>; // buildings in town, and what they ask for
};

export const DELIVERY_SCHEMA = `
CREATE TABLE IF NOT EXISTS orders (
  player_id INTEGER NOT NULL REFERENCES players(id),
  job INTEGER NOT NULL,
  n INTEGER NOT NULL, -- how many of this job came before
  ready_at INTEGER NOT NULL,
  PRIMARY KEY (player_id, job)
) STRICT;`;

/** Buildings in town order goods from the farm. A big order needs something big to drive. */
export class Deliveries {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.deliver = (id, p) => this.deliver(id, p);
    game.moreActions.skip_order = (id, p) => this.skip(id, p);
  }

  view(playerId: number) {
    const rows = new Map(this.game.db.prepare('SELECT job, n, ready_at FROM orders WHERE player_id = ?').all(playerId).map((r) => [Number(r.job), r]));
    return catalog.deliveries.jobs.map((_, job) => {
      const row = rows.get(job);
      const n = Number(row?.n ?? 0);
      return { job, n, ...this.order(playerId, job, n), readyAt: Number(row?.ready_at ?? 0) };
    });
  }

  /** Worked out from the numbers alone, so only the count is stored. */
  private order(playerId: number, job: number, n: number) {
    const { places, jobs } = catalog.deliveries;
    const { from, to, pay } = jobs[job]!;
    const dice = hash(`order:${playerId}:${job}:${n}`);
    const roll = (part: number, sides: number) => parseInt(dice.slice(part * 8, part * 8 + 8), 16) % sides;
    const place = Object.keys(places)[roll(0, Object.keys(places).length)]!;
    const item = places[place]![roll(1, places[place]!.length)]!;
    const qty = from + roll(2, to - from + 1);
    return { place, item, qty, coins: Math.ceil(catalog.items[item]!.sellPrice! * qty * pay) };
  }

  /** What fits on whatever the player is on right now. */
  private room(playerId: number) {
    if (this.game.stable.ridden(playerId)) return catalog.horses.cargo;
    const vehicle = this.game.garage.riding(playerId);
    return vehicle ? catalog.vehicles.kinds[vehicle.kind]!.cargo : catalog.deliveries.onFoot;
  }

  /** The number says which order was seen, so pressing twice never fills the next one. */
  private open(playerId: number, { job, n }: Params) {
    const order = this.view(playerId).find((o) => o.job === job);
    if (!order) throw new GameError(400, 'bad_request');
    if (order.n !== n || order.readyAt > this.game.now()) throw new GameError(409, 'order_gone');
    return order;
  }

  private next(playerId: number, job: number, n: number, minutes: number) {
    this.game.db.prepare('INSERT OR REPLACE INTO orders (player_id, job, n, ready_at) VALUES (?, ?, ?, ?)').run(playerId, job, n + 1, this.game.now() + minutes * 60_000);
  }

  private deliver(playerId: number, p: Params) {
    const { job, n, place, item, qty, coins } = this.open(playerId, p);
    if (qty > this.room(playerId)) throw new GameError(409, 'too_much_to_carry');
    this.game.takeItem(playerId, item, qty);
    this.game.db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(coins, playerId);
    this.next(playerId, job, n, catalog.deliveries.waitMinutes);
    return { item, qty, coins, place };
  }

  private skip(playerId: number, p: Params) {
    const { job, n } = this.open(playerId, p);
    this.next(playerId, job, n, catalog.deliveries.skipMinutes);
    return {};
  }
}
