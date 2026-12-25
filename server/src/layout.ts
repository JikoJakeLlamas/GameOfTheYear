import { catalog, type Game, GameError, type Params, type Rect } from './game.ts';

/** What can stand on a farm. front: the side that stays free, so people can reach it. */
export type Building = {
  name: string;
  w: number;
  h: number;
  front?: string; // south or west
  /** What the Construction Company asks. Without a price every farm has it from the start. */
  price?: number;
  wood?: number;
  text?: string;
  /** Where it stands on a new farm. */
  start?: { x: number; y: number };
  /** Where it stands on farms from before players could choose. */
  old?: { x: number; y: number };
};
type Spot = { x: number; y: number };

export const LAYOUT_SCHEMA = `
CREATE TABLE IF NOT EXISTS buildings ( -- also the house and the field
  player_id INTEGER NOT NULL REFERENCES players(id),
  kind TEXT NOT NULL,
  x INTEGER, -- NULL: bought, and waiting for a place
  y INTEGER,
  PRIMARY KEY (player_id, kind)
) STRICT;`;

const has = (r: Rect, x: number, y: number) => x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h;
const meet = (a: Rect, b: Rect) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
const about = (kind: string): Building => {
  const building = Object.hasOwn(catalog.buildings, kind) ? catalog.buildings[kind] : undefined;
  if (!building) throw new GameError(400, 'unknown_building');
  return building;
};
const rect = (kind: string, { x, y }: Spot): Rect => ({ x, y, w: about(kind).w, h: about(kind).h });
/** With the free side in front of it. */
const withFront = (kind: string, spot: Spot): Rect => {
  const r = rect(kind, spot);
  const { front } = about(kind);
  return front === 'south' ? { ...r, h: r.h + 1 } : front === 'west' ? { ...r, x: r.x - 1, w: r.w + 1 } : r;
};

/** Where everything stands. A new farm has a house and a field, which the player places first. Everything else is bought at the Construction Company, and all of it can be moved. */
export class Layout {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.settle = (id, p) => this.settle(id, p);
    game.moreActions.buy_building = (id, p) => this.buy(id, p);
    game.moreActions.place_building = (id, p) => this.place(id, p);
  }

  /** What a new farm begins with. */
  begin(playerId: number) {
    const add = this.game.db.prepare('INSERT INTO buildings (player_id, kind, x, y) VALUES (?, ?, ?, ?)');
    for (const [kind, { start }] of Object.entries(catalog.buildings)) if (start) add.run(playerId, kind, start.x, start.y);
  }

  /** For farms from before players could choose: what they had stays where it was, and so do the homes of their animals. */
  asBefore(playerId: number) {
    const { db } = this.game;
    const kinds = new Set(db.prepare('SELECT DISTINCT kind FROM animals WHERE player_id = ?').all(playerId).map((r) => String(r.kind)));
    const add = db.prepare('INSERT INTO buildings (player_id, kind, x, y) VALUES (?, ?, ?, ?)');
    for (const [kind, { old }] of Object.entries(catalog.buildings)) {
      const has = kind === 'barn' ? [...kinds].some((k) => k in catalog.buildings) : kind === 'greenhouse' ? this.game.greenhouse.step(playerId) > 0 : !(kind in catalog.animals) || kinds.has(kind);
      if (old && has) add.run(playerId, kind, old.x, old.y);
    }
  }

  /** places: every building of this farm, or null for one that still waits. Farms from before have no field: there crops grow on all their land. */
  view(playerId: number): { settled: boolean; places: Record<string, Spot | null> } {
    const { settled } = this.game.db.prepare('SELECT settled FROM players WHERE id = ?').get(playerId)!;
    const rows = this.game.db.prepare('SELECT kind, x, y FROM buildings WHERE player_id = ? ORDER BY kind').all(playerId);
    return { settled: settled === 1, places: Object.fromEntries(rows.map((r) => [String(r.kind), r.x === null ? null : { x: Number(r.x), y: Number(r.y) }])) };
  }

  /** Whether it stands on the farm, ready to use. */
  stands(playerId: number, kind: string) {
    return this.game.db.prepare('SELECT 1 FROM buildings WHERE player_id = ? AND kind = ? AND x IS NOT NULL').get(playerId, kind) !== undefined;
  }

  /** All the ground inside the fence, and the way in from the gate, which stays free. */
  private ground(playerId: number): { yard: Rect; gate: Rect } {
    const { yard, gate } = catalog.farm;
    const more = this.game.land(playerId).rows - catalog.land[0]!.rows;
    return { yard: { ...yard, h: yard.h + more }, gate: { ...gate, y: gate.y + more } };
  }

  /** Whether a tile is on the farm and free of buildings. */
  isOpen(playerId: number, x: number, y: number) {
    const { yard, gate } = this.ground(playerId);
    if (!has(yard, x, y) || has(gate, x, y)) return false;
    return !Object.entries(this.view(playerId).places).some(([kind, spot]) => spot && kind !== 'field' && has(rect(kind, spot), x, y));
  }

  /** Whether crops can grow here. Land that was bought later is field too. */
  isField(playerId: number, x: number, y: number) {
    const { field } = this.view(playerId).places;
    const { rows } = this.game.land(playerId);
    const first = field ? catalog.land[0]!.rows : 0;
    return (field ? has(rect('field', field), x, y) : false) || has({ x: 0, y: first, w: catalog.farm.size, h: rows - first }, x, y);
  }

  private spot(value: unknown): Spot {
    const { x, y } = (value ?? {}) as { x?: unknown; y?: unknown };
    if (!Number.isInteger(x) || !Number.isInteger(y)) throw new GameError(400, 'bad_tile');
    return { x: x as number, y: y as number };
  }

  /** Throws when it does not fit there. places: where everything else is. */
  private check(playerId: number, kind: string, spot: Spot, places: Record<string, Spot | null>) {
    const { yard, gate } = this.ground(playerId);
    const [body, whole] = [rect(kind, spot), withFront(kind, spot)];
    if (whole.x < yard.x || whole.y < yard.y || whole.x + whole.w > yard.x + yard.w || whole.y + whole.h > yard.y + yard.h) throw new GameError(400, 'bad_tile');
    if (meet(body, gate)) throw new GameError(409, 'gate_in_way');
    for (const [other, at] of Object.entries(places))
      if (at && other !== kind && (meet(whole, rect(other, at)) || meet(body, withFront(other, at)))) throw new GameError(409, 'too_close');
    const { db } = this.game;
    const crops = db.prepare('SELECT x, y FROM plantings WHERE player_id = ?').all(playerId);
    if (kind === 'field') {
      const first = catalog.land[0]!.rows;
      const bought = { x: 0, y: first, w: catalog.farm.size, h: this.game.land(playerId).rows - first };
      if (crops.some((t) => ![body, bought].some((r) => has(r, Number(t.x), Number(t.y))))) throw new GameError(409, 'crops_outside');
      return;
    }
    const things = db.prepare('SELECT x, y FROM decor WHERE player_id = ?1 UNION ALL SELECT x, y FROM trees WHERE player_id = ?1').all(playerId);
    if ([...crops, ...things].some((t) => has(whole, Number(t.x), Number(t.y)))) throw new GameError(409, 'things_in_way');
  }

  private put(playerId: number, kind: string, { x, y }: Spot) {
    this.game.db.prepare('UPDATE buildings SET x = ?, y = ? WHERE player_id = ? AND kind = ?').run(x, y, playerId, kind);
  }

  /** The first thing a player does: a place for the house, and one for the field. */
  private settle(playerId: number, p: Params) {
    const { settled, places } = this.view(playerId);
    if (settled) throw new GameError(409, 'bad_request');
    const [house, field] = [this.spot(p.house), this.spot(p.field)];
    this.check(playerId, 'house', house, { ...places, field });
    this.check(playerId, 'field', field, { ...places, house });
    this.put(playerId, 'house', house);
    this.put(playerId, 'field', field);
    this.game.db.prepare('UPDATE players SET settled = 1 WHERE id = ?').run(playerId);
    return {};
  }

  private buy(playerId: number, p: Params) {
    const kind = String(p.kind);
    const { price, wood } = about(kind);
    if (price === undefined) throw new GameError(400, 'not_traded');
    if (kind in this.view(playerId).places) throw new GameError(409, 'already_owned');
    if (wood) this.game.takeItem(playerId, 'wood', wood);
    this.game.pay(playerId, price);
    this.game.db.prepare('INSERT INTO buildings (player_id, kind) VALUES (?, ?)').run(playerId, kind);
    if (kind === 'greenhouse') this.game.greenhouse.open(playerId);
    return { kind, coins: -price };
  }

  /** The first place for something new, or another one for what already stands. Moving is free. */
  private place(playerId: number, p: Params) {
    const kind = String(p.kind);
    about(kind);
    const { places } = this.view(playerId);
    if (!(kind in places)) throw new GameError(409, 'not_built');
    const spot = this.spot(p);
    this.check(playerId, kind, spot, places);
    this.put(playerId, kind, spot);
    return { kind, moved: places[kind] !== null };
  }
}
