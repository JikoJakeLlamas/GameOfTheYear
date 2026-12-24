import { catalog, type Game, GameError, type Params } from './game.ts';

export type VehicleCatalog = {
  paintPrice: number;
  colors: string[];
  /** speed: how many times as fast as walking. cargo: how many things of an order fit on it. */
  kinds: Record<string, { name: string; price: number; speed: number; cargo: number }>;
};
export type Vehicle = { kind: string; color: string };

export const GARAGE_SCHEMA = `
CREATE TABLE IF NOT EXISTS vehicles (
  player_id INTEGER NOT NULL REFERENCES players(id),
  kind TEXT NOT NULL,
  color TEXT NOT NULL,
  riding INTEGER NOT NULL DEFAULT 0, -- at most one at a time
  PRIMARY KEY (player_id, kind)
) STRICT;`;

/** Vehicles are bought once with coins and kept. */
export class Garage {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.buy_vehicle = (id, p) => this.buy(id, p);
    game.moreActions.paint_vehicle = (id, p) => this.paint(id, p);
    game.moreActions.ride = (id, p) => this.ride(id, p.kind, p.animalId);
  }

  vehicles(playerId: number): Vehicle[] {
    return this.game.db.prepare('SELECT kind, color FROM vehicles WHERE player_id = ? ORDER BY rowid').all(playerId).map((r) => ({ kind: String(r.kind), color: String(r.color) }));
  }

  /** What the player is on, or null. */
  riding(playerId: number): Vehicle | null {
    const row = this.game.db.prepare('SELECT kind, color FROM vehicles WHERE player_id = ? AND riding = 1').get(playerId);
    return row ? { kind: String(row.kind), color: String(row.color) } : null;
  }

  private read(p: Params): Vehicle {
    const { kind, color } = p;
    if (typeof kind !== 'string' || !Object.hasOwn(catalog.vehicles.kinds, kind)) throw new GameError(400, 'unknown_vehicle');
    if (typeof color !== 'string' || !catalog.vehicles.colors.includes(color)) throw new GameError(400, 'bad_color');
    return { kind, color };
  }

  private buy(playerId: number, p: Params) {
    const { kind, color } = this.read(p);
    if (this.vehicles(playerId).some((v) => v.kind === kind)) throw new GameError(409, 'already_owned');
    const { price } = catalog.vehicles.kinds[kind]!;
    this.game.pay(playerId, price);
    this.game.db.prepare('INSERT INTO vehicles (player_id, kind, color) VALUES (?, ?, ?)').run(playerId, kind, color);
    this.ride(playerId, kind);
    return { kind, coins: -price };
  }

  private paint(playerId: number, p: Params) {
    const { kind, color } = this.read(p);
    const mine = this.vehicles(playerId).find((v) => v.kind === kind);
    if (!mine) throw new GameError(409, 'not_owned');
    if (mine.color === color) throw new GameError(409, 'same_color');
    this.game.pay(playerId, catalog.vehicles.paintPrice);
    this.game.db.prepare('UPDATE vehicles SET color = ? WHERE player_id = ? AND kind = ?').run(color, playerId, kind);
    return { kind, coins: -catalog.vehicles.paintPrice };
  }

  /** Gets on a vehicle or a horse, or off with null. */
  private ride(playerId: number, kind: unknown, animalId?: unknown) {
    if (kind === 'horse') {
      this.game.stable.mount(playerId, animalId);
      this.game.db.prepare('UPDATE vehicles SET riding = 0 WHERE player_id = ?').run(playerId);
      return {};
    }
    if (kind !== null && !this.vehicles(playerId).some((v) => v.kind === kind)) throw new GameError(409, 'not_owned');
    this.game.stable.dismount(playerId);
    this.game.db.prepare('UPDATE vehicles SET riding = (kind = ?) WHERE player_id = ?').run(kind === null ? '' : (kind as string), playerId);
    return {};
  }
}
