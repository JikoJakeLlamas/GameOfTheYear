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
/** turn: quarter turns to the left, seen from above. Left out when it stands as it was drawn. */
type Spot = { x: number; y: number; turn?: number };

export const LAYOUT_SCHEMA = `
CREATE TABLE IF NOT EXISTS buildings ( -- also the house and the field
  player_id INTEGER NOT NULL REFERENCES players(id),
  kind TEXT NOT NULL,
  x INTEGER, -- NULL: bought, and waiting for a place
  y INTEGER,
  PRIMARY KEY (player_id, kind)
) STRICT;
CREATE TABLE IF NOT EXISTS ground ( -- what the player made of the grass
  player_id INTEGER NOT NULL REFERENCES players(id),
  x INTEGER NOT NULL,
  y INTEGER NOT NULL,
  kind TEXT NOT NULL, -- soil, or a kind of path
  PRIMARY KEY (player_id, x, y)
) STRICT;
CREATE TABLE IF NOT EXISTS felled ( -- where a tree of the meadow stood that the player cut down or moved
  player_id INTEGER NOT NULL REFERENCES players(id),
  x INTEGER NOT NULL,
  y INTEGER NOT NULL,
  PRIMARY KEY (player_id, x, y)
) STRICT, WITHOUT ROWID;`;

const SOIL = 'soil';
const SIDES = ['south', 'east', 'north', 'west'];
const MOST_TILES = 400; // in one request
const WILD = ['shade_tree', 'blossom_tree']; // what grows in the meadow

const has = (r: Rect, x: number, y: number) => x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h;
const meet = (a: Rect, b: Rect) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
const about = (kind: string): Building => {
  const building = Object.hasOwn(catalog.buildings, kind) ? catalog.buildings[kind] : undefined;
  if (!building) throw new GameError(400, 'unknown_building');
  return building;
};
const rect = (kind: string, { x, y, turn = 0 }: Spot): Rect => {
  const { w, h } = about(kind);
  return turn % 2 ? { x, y, w: h, h: w } : { x, y, w, h };
};
/** With the free side in front of it. */
const withFront = (kind: string, spot: Spot): Rect => {
  const r = rect(kind, spot);
  const { front } = about(kind);
  if (!front) return r;
  switch (SIDES[(SIDES.indexOf(front) + (spot.turn ?? 0)) % 4]) {
    case 'south':
      return { ...r, h: r.h + 1 };
    case 'east':
      return { ...r, w: r.w + 1 };
    case 'north':
      return { ...r, y: r.y - 1, h: r.h + 1 };
    default:
      return { ...r, x: r.x - 1, w: r.w + 1 };
  }
};

/** Where everything stands. A new farm is empty but for the few things at its gate. The player finds a place for the house first, and then plows a field. Everything else is bought at the Construction Company, and all of it can be moved. */
export class Layout {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.settle = (id, p) => this.settle(id, p);
    game.moreActions.buy_building = (id, p) => this.buy(id, p);
    game.moreActions.place_building = (id, p) => this.place(id, p);
    game.moreActions.lay_ground = (id, p) => this.lay(id, p);
    game.moreActions.move_thing = (id, p) => this.move(id, p);
  }

  /** What a new farm begins with. */
  begin(playerId: number) {
    const add = this.game.db.prepare('INSERT INTO buildings (player_id, kind, x, y) VALUES (?, ?, ?, ?)');
    for (const [kind, { start }] of Object.entries(catalog.buildings)) if (start && kind !== 'field') add.run(playerId, kind, start.x, start.y);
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

  /**
   * For farms whose fence was moved. What still fits stays where it is. Bought buildings outside wait for a new place; the house, the field
   * with its crops and what every farm has go to the closest free one. Fruit trees move too, and decorations go back into the bag.
   */
  refit(playerId: number) {
    const { db } = this.game;
    const { yard, gate } = this.ground(playerId);
    const places = this.view(playerId).places;
    const inside = (kind: string, spot: Spot) => {
      const whole = withFront(kind, spot);
      return whole.x >= yard.x && whole.y >= yard.y && whole.x + whole.w <= yard.x + yard.w && whole.y + whole.h <= yard.y + yard.h && !meet(rect(kind, spot), gate);
    };
    const near = (from: Spot) => {
      const spots: Spot[] = [];
      for (let x = yard.x; x < yard.x + yard.w; x++) for (let y = yard.y; y < yard.y + yard.h; y++) spots.push({ x, y });
      return spots.sort((a, b) => (a.x - from.x) ** 2 + (a.y - from.y) ** 2 - (b.x - from.x) ** 2 - (b.y - from.y) ** 2);
    };
    const wait = (kind: string) => {
      places[kind] = null;
      db.prepare('UPDATE buildings SET x = NULL, y = NULL WHERE player_id = ? AND kind = ?').run(playerId, kind);
    };
    const homeless: [string, Spot][] = [];
    for (const [kind, spot] of Object.entries(places))
      if (spot && !inside(kind, spot)) {
        wait(kind);
        if (about(kind).price === undefined) homeless.push([kind, spot]);
      }
    const bagged = db.prepare('DELETE FROM decor WHERE player_id = ? AND x = ? AND y = ?');
    const bag = (t: Record<string, unknown>) => {
      bagged.run(playerId, Number(t.x), Number(t.y));
      this.game.addItem(playerId, String(t.kind), 1);
    };
    const decor = () => db.prepare('SELECT x, y, kind FROM decor WHERE player_id = ?').all(playerId);
    for (const d of decor()) if (!this.isOpen(playerId, Number(d.x), Number(d.y))) bag(d);
    const lost = db.prepare('SELECT rowid AS id, x, y, kind FROM trees WHERE player_id = ?').all(playerId).filter((t) => !this.isOpen(playerId, Number(t.x), Number(t.y)));
    // The crops of a field that moves come along.
    const field = homeless.find(([kind]) => kind === 'field')?.[1];
    const crops = field ? db.prepare('SELECT rowid AS id, x, y FROM plantings WHERE player_id = ?').all(playerId).filter((t) => has(rect('field', field), Number(t.x), Number(t.y))) : [];
    const move = db.prepare('UPDATE plantings SET x = ?, y = ? WHERE rowid = ?');
    for (const [i, t] of crops.entries()) move.run(-1000 - i, 0, t.id!);
    const free = (kind: string, spot: Spot) => {
      try {
        if (kind !== 'field') this.check(playerId, kind, spot, places);
        else {
          const body = rect(kind, spot);
          if (!inside(kind, spot) || Object.entries(places).some(([other, at]) => at && meet(body, withFront(other, at)))) return false;
          return !db.prepare('SELECT x, y FROM decor WHERE player_id = ?1 UNION ALL SELECT x, y FROM trees WHERE player_id = ?1 UNION ALL SELECT x, y FROM plantings WHERE player_id = ?1').all(playerId).some((t) => has(body, Number(t.x), Number(t.y)));
        }
        return true;
      } catch (e) {
        if (e instanceof GameError) return false;
        throw e;
      }
    };
    homeless.sort(([a], [b]) => rect(b, { x: 0, y: 0 }).w * rect(b, { x: 0, y: 0 }).h - rect(a, { x: 0, y: 0 }).w * rect(a, { x: 0, y: 0 }).h);
    for (const [kind, was] of homeless) {
      const spots = near(was);
      let spot = spots.find((s) => free(kind, s));
      if (!spot) for (const d of decor()) bag(d);
      while (!(spot ??= spots.find((s) => free(kind, s)))) {
        // Something bought makes room, the biggest first.
        const [big] = Object.entries(places).filter(([k, at]) => at && about(k).price !== undefined).sort(([a], [b]) => about(b).w * about(b).h - about(a).w * about(a).h);
        if (!big) break;
        wait(big[0]);
      }
      if (!spot) throw new Error(`no room for the ${kind} of player ${playerId}`);
      places[kind] = spot;
      this.put(playerId, kind, spot);
      if (kind === 'field') for (const t of crops) move.run(Number(t.x) + spot.x - was.x, Number(t.y) + spot.y - was.y, t.id!);
    }
    const taken = () => new Set(['plantings', 'decor', 'trees'].flatMap((table) => db.prepare(`SELECT x, y FROM ${table} WHERE player_id = ?`).all(playerId).map((t) => `${t.x} ${t.y}`)));
    for (const t of lost) {
      const full = taken();
      const spot = near({ x: Number(t.x), y: Number(t.y) }).find(({ x, y }) => !full.has(`${x} ${y}`) && this.isOpen(playerId, x, y) && !Object.entries(places).some(([kind, at]) => at && has(withFront(kind, at), x, y)));
      if (spot) db.prepare('UPDATE trees SET x = ?, y = ? WHERE rowid = ?').run(spot.x, spot.y, t.id!);
      else {
        db.prepare('DELETE FROM trees WHERE rowid = ?').run(t.id!);
        this.game.addItem(playerId, catalog.trees[String(t.kind)]!.sapling, 1);
      }
    }
    db.prepare('UPDATE players SET rev = rev + 1 WHERE id = ?').run(playerId);
  }

  /**
   * For farms from when the field had a fixed shape: it becomes plowed tiles, which the player can change one by one.
   * Even older farms could plant on 20 x 20 tiles. They get the usual amount around their crops, and may plow as much as they had.
   */
  freeField(playerId: number) {
    const { db } = this.game;
    const { settled, places } = this.view(playerId);
    if (!settled) return;
    const bought = 5 * (catalog.land.indexOf(this.game.land(playerId)));
    const { yard, gate } = this.ground(playerId);
    const areas: Rect[] = places.field ? [rect('field', places.field), { x: 0, y: 20, w: 20, h: bought }] : [{ x: 0, y: 0, w: 20, h: 20 + bought }];
    const stand = Object.entries(places).flatMap(([kind, spot]) => (spot && kind !== 'field' ? [rect(kind, spot)] : []));
    const field: Spot[] = [];
    for (let x = yard.x; x < yard.x + yard.w; x++)
      for (let y = yard.y; y < yard.y + yard.h; y++) if (areas.some((r) => has(r, x, y)) && !has(gate, x, y) && !stand.some((r) => has(r, x, y))) field.push({ x, y });
    const crops = db.prepare('SELECT x, y FROM plantings WHERE player_id = ?').all(playerId).map((r) => ({ x: Number(r.x), y: Number(r.y) }));
    let soil = [...crops, ...field];
    const { soil: most } = this.game.land(playerId);
    if (!places.field) {
      const house = places.house ? rect('house', places.house) : { x: 8, y: 4, w: 4, h: 4 };
      const middle = crops.length ? { x: crops.reduce((n, t) => n + t.x, 0) / crops.length, y: crops.reduce((n, t) => n + t.y, 0) / crops.length } : { x: house.x + house.w / 2, y: house.y + house.h + 5 };
      const used = new Set(['decor', 'trees'].flatMap((table) => db.prepare(`SELECT x, y FROM ${table} WHERE player_id = ?`).all(playerId).map((t) => `${t.x} ${t.y}`)));
      const away = (t: Spot) => Math.max(Math.abs(t.x - middle.x), Math.abs(t.y - middle.y));
      const near = field.filter((t) => !used.has(`${t.x} ${t.y}`)).sort((a, b) => away(a) - away(b));
      soil = [...crops, ...near.slice(0, Math.max(0, most / 2 - crops.length))]; // the rest is theirs to plow
    }
    this.plow(playerId, soil);
    db.prepare('UPDATE players SET soil_more = ? WHERE id = ?').run(Math.max(0, field.length - most), playerId);
    db.prepare("DELETE FROM buildings WHERE player_id = ? AND kind = 'field'").run(playerId);
  }

  plow(playerId: number, tiles: Spot[]) {
    const add = this.game.db.prepare('INSERT INTO ground (player_id, x, y, kind) VALUES (?, ?, ?, ?) ON CONFLICT DO UPDATE SET kind = excluded.kind');
    for (const { x, y } of tiles) add.run(playerId, x, y, SOIL);
  }

  /** How many tiles may be plowed, and how many may be paths. */
  private most(playerId: number) {
    const { soil, paths } = this.game.land(playerId);
    const { soil_more } = this.game.db.prepare('SELECT soil_more FROM players WHERE id = ?').get(playerId)!;
    return { soil: soil + Number(soil_more), paths };
  }

  /** What the player made of the grass: x and y of every tile, in turn, for each kind. */
  tiles(playerId: number) {
    const kinds: Record<string, number[]> = {};
    for (const { x, y, kind } of this.game.db.prepare('SELECT x, y, kind FROM ground WHERE player_id = ? ORDER BY kind, y, x').all(playerId)) (kinds[String(kind)] ??= []).push(Number(x), Number(y));
    const felled = this.game.db.prepare('SELECT x, y FROM felled WHERE player_id = ? ORDER BY y, x').all(playerId).flatMap((t) => [Number(t.x), Number(t.y)]);
    return { kinds, most: this.most(playerId), felled };
  }

  /** Makes grass into soil or a path, or back into grass. Tiles where that cannot be are left as they are. Free, so that nobody is afraid to try. */
  private lay(playerId: number, p: Params) {
    const { kind, tiles } = p;
    if (typeof kind !== 'string' || !['grass', SOIL, ...catalog.farm.paths].includes(kind)) throw new GameError(400, 'bad_request');
    if (!Array.isArray(tiles) || tiles.length === 0 || tiles.length > MOST_TILES) throw new GameError(400, 'bad_request');
    const { db } = this.game;
    const wanted = tiles.map((t) => (Array.isArray(t) ? this.spot({ x: t[0], y: t[1] }) : this.spot(t)));
    const now = new Map(db.prepare('SELECT x, y, kind FROM ground WHERE player_id = ?').all(playerId).map((t) => [`${t.x} ${t.y}`, String(t.kind)]));
    const taken = (table: string) => new Set(db.prepare(`SELECT x, y FROM ${table} WHERE player_id = ?`).all(playerId).map((t) => `${t.x} ${t.y}`));
    const [crops, trees] = [taken('plantings'), taken('trees')];
    const { yard, gate } = this.ground(playerId);
    const stand = Object.entries(this.view(playerId).places).flatMap(([kind, spot]) => (spot ? [rect(kind, spot)] : []));
    const most = this.most(playerId);
    const group = (k: string | undefined): 'soil' | 'paths' | undefined => (k === undefined || k === 'grass' ? undefined : k === SOIL ? 'soil' : 'paths');
    const count = { soil: 0, paths: 0 };
    for (const k of now.values()) count[group(k)!]++;
    const remove = db.prepare('DELETE FROM ground WHERE player_id = ? AND x = ? AND y = ?');
    const add = db.prepare('INSERT INTO ground (player_id, x, y, kind) VALUES (?, ?, ?, ?) ON CONFLICT DO UPDATE SET kind = excluded.kind');
    let [laid, problem] = [0, 'nothing_here'];
    for (const { x, y } of wanted) {
      const key = `${x} ${y}`;
      const before = now.get(key);
      if ((before ?? 'grass') === kind) continue;
      if (!has(yard, x, y) || stand.some((r) => has(r, x, y)) || (kind === SOIL && has(gate, x, y))) {
        problem = 'bad_tile';
        continue;
      }
      if (crops.has(key) || (kind !== 'grass' && trees.has(key))) {
        problem = 'tile_occupied';
        continue;
      }
      const [from, to] = [group(before), group(kind)];
      if (to && to !== from && count[to] >= most[to]) {
        problem = to === 'soil' ? 'soil_full' : 'paths_full';
        continue;
      }
      if (from) count[from]--;
      if (to) count[to]++;
      if (kind === 'grass') remove.run(playerId, x, y);
      else add.run(playerId, x, y, kind);
      now.set(key, kind);
      laid++;
    }
    if (!laid) throw new GameError(409, problem);
    return { kind, qty: laid, laid, ...(laid < wanted.length && ['soil_full', 'paths_full'].includes(problem) ? { problem } : {}) };
  }

  /** Only the game knows where the trees of the meadow stand. So each tile counts once, and there are only as many as such a land can have. */
  fell(playerId: number, x: number, y: number, kind: unknown) {
    const { db } = this.game;
    const { w, h } = this.game.land(playerId);
    const { n } = db.prepare('SELECT count(*) AS n FROM felled WHERE player_id = ?').get(playerId)!;
    if (typeof kind !== 'string' || !WILD.includes(kind)) throw new GameError(400, 'unknown_tree');
    if (!this.isOpen(playerId, x, y) || Number(n) >= (w * h) / 30) throw new GameError(409, 'nothing_here');
    const { changes } = db.prepare('INSERT OR IGNORE INTO felled (player_id, x, y) VALUES (?, ?, ?)').run(playerId, x, y);
    if (!changes) throw new GameError(409, 'nothing_here');
    return kind;
  }

  /**
   * Puts what is on one tile somewhere else, for free: a decoration, a tree that goes on growing, or a whole plot of soil with its crops.
   * Of a path only one tile moves.
   */
  private move(playerId: number, p: Params) {
    const { db } = this.game;
    const from = this.spot(p.from);
    const to = this.spot(p.to);
    const [dx, dy] = [to.x - from.x, to.y - from.y];
    if (!dx && !dy) throw new GameError(409, 'bad_request');
    const at = (table: string) => db.prepare(`SELECT kind FROM ${table} WHERE player_id = ? AND x = ? AND y = ?`).get(playerId, from.x, from.y)?.kind;
    const rows = (table: string) => new Set(db.prepare(`SELECT x, y FROM ${table} WHERE player_id = ?`).all(playerId).map((t) => `${t.x} ${t.y}`));
    const table = ['decor', 'trees'].find((name) => at(name) !== undefined);
    if (table || p.wild !== undefined) {
      if (!this.isOpen(playerId, to.x, to.y)) throw new GameError(400, 'bad_tile');
      if (['plantings', 'decor', 'trees'].some((name) => rows(name).has(`${to.x} ${to.y}`))) throw new GameError(409, 'tile_occupied');
      if (table) db.prepare(`UPDATE ${table} SET x = ?, y = ? WHERE player_id = ? AND x = ? AND y = ?`).run(to.x, to.y, playerId, from.x, from.y);
      else db.prepare('INSERT INTO decor (player_id, x, y, kind) VALUES (?, ?, ?, ?)').run(playerId, to.x, to.y, this.fell(playerId, from.x, from.y, p.wild));
      return { moved: 1 };
    }
    const kind = at('ground');
    if (kind === undefined) throw new GameError(409, 'nothing_here');
    const all = new Map(db.prepare('SELECT x, y, kind FROM ground WHERE player_id = ?').all(playerId).map((t) => [`${t.x} ${t.y}`, { x: Number(t.x), y: Number(t.y), kind: String(t.kind) }]));
    const plot = new Map([[`${from.x} ${from.y}`, from]]);
    if (kind === SOIL)
      for (const { x, y } of plot.values())
        for (const [nx, ny] of [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]] as const) if (all.get(`${nx} ${ny}`)?.kind === SOIL) plot.set(`${nx} ${ny}`, { x: nx, y: ny });
    const { yard, gate } = this.ground(playerId);
    const stand = Object.entries(this.view(playerId).places).flatMap(([name, spot]) => (spot ? [rect(name, spot)] : []));
    const [crops, trees, decor] = [rows('plantings'), rows('trees'), rows('decor')];
    for (const { x, y } of plot.values()) {
      const [nx, ny] = [x + dx, y + dy];
      const key = `${nx} ${ny}`;
      if (!has(yard, nx, ny) || stand.some((r) => has(r, nx, ny)) || (kind === SOIL && has(gate, nx, ny))) throw new GameError(400, 'bad_tile');
      if (!plot.has(key) && (all.has(key) || crops.has(key))) throw new GameError(409, 'tile_occupied');
      if (trees.has(key) || (kind === SOIL && decor.has(key))) throw new GameError(409, 'tile_occupied');
    }
    const remove = db.prepare('DELETE FROM ground WHERE player_id = ? AND x = ? AND y = ?');
    const add = db.prepare('INSERT INTO ground (player_id, x, y, kind) VALUES (?, ?, ?, ?)');
    for (const { x, y } of plot.values()) remove.run(playerId, x, y);
    for (const { x, y } of plot.values()) add.run(playerId, x + dx, y + dy, String(kind));
    // First far away, so that no two crops are ever on the same tile.
    const growing = db.prepare('SELECT rowid AS id, x, y FROM plantings WHERE player_id = ?').all(playerId).filter((t) => plot.has(`${t.x} ${t.y}`));
    const put = db.prepare('UPDATE plantings SET x = ?, y = ? WHERE rowid = ?');
    for (const [i, t] of growing.entries()) put.run(-1000 - i, 0, t.id!);
    for (const t of growing) put.run(Number(t.x) + dx, Number(t.y) + dy, t.id!);
    return { moved: plot.size };
  }

  /** places: every building of this farm, or null for one that still waits. The field is only among them while the player looks for its first place. */
  view(playerId: number): { settled: boolean; places: Record<string, Spot | null> } {
    const { settled } = this.game.db.prepare('SELECT settled FROM players WHERE id = ?').get(playerId)!;
    const rows = this.game.db.prepare('SELECT kind, x, y, turn FROM buildings WHERE player_id = ? ORDER BY kind').all(playerId);
    return { settled: settled === 1, places: Object.fromEntries(rows.map((r) => [String(r.kind), r.x === null ? null : { x: Number(r.x), y: Number(r.y), ...(r.turn ? { turn: Number(r.turn) } : {}) }])) };
  }

  /** Whether it stands on the farm, ready to use. */
  stands(playerId: number, kind: string) {
    return this.game.db.prepare('SELECT 1 FROM buildings WHERE player_id = ? AND kind = ? AND x IS NOT NULL').get(playerId, kind) !== undefined;
  }

  /** All the ground inside the fence, and the way in from the gate, which stays free. */
  private ground(playerId: number): { yard: Rect; gate: Rect } {
    const { yard, gate } = catalog.farm;
    const { w, h } = this.game.land(playerId);
    return { yard: { ...yard, w, h }, gate: { ...gate, y: gate.y + h - yard.h } };
  }

  /** Whether a tile is on the farm and free of buildings. */
  isOpen(playerId: number, x: number, y: number) {
    const { yard, gate } = this.ground(playerId);
    if (!has(yard, x, y) || has(gate, x, y)) return false;
    return !Object.entries(this.view(playerId).places).some(([kind, spot]) => spot && kind !== 'field' && has(rect(kind, spot), x, y));
  }

  /** Whether crops can grow here: the player plowed it. */
  isField(playerId: number, x: number, y: number) {
    return this.game.db.prepare('SELECT 1 FROM ground WHERE player_id = ? AND x = ? AND y = ? AND kind = ?').get(playerId, x, y, SOIL) !== undefined;
  }

  private spot(value: unknown): Spot {
    const { x, y, turn = 0 } = (value ?? {}) as { x?: unknown; y?: unknown; turn?: unknown };
    if (!Number.isInteger(x) || !Number.isInteger(y) || ![0, 1, 2, 3].includes(turn as number)) throw new GameError(400, 'bad_tile');
    return { x: x as number, y: y as number, ...(turn ? { turn: turn as number } : {}) };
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
    const things = db.prepare('SELECT x, y FROM decor WHERE player_id = ?1 UNION ALL SELECT x, y FROM trees WHERE player_id = ?1').all(playerId);
    if ([...crops, ...things].some((t) => has(whole, Number(t.x), Number(t.y)))) throw new GameError(409, 'things_in_way');
  }

  private put(playerId: number, kind: string, spot: Spot) {
    const { x, y, w, h } = rect(kind, spot);
    this.game.db.prepare('UPDATE buildings SET x = ?, y = ?, turn = ? WHERE player_id = ? AND kind = ?').run(x, y, spot.turn ?? 0, playerId, kind);
    // Soil and paths make way for it.
    this.game.db.prepare('DELETE FROM ground WHERE player_id = ? AND x >= ? AND x < ? AND y >= ? AND y < ?').run(playerId, x, x + w, y, y + h);
  }

  /** The first thing a player does: a place for the house. The field is theirs to plow. Games from before also send a place for one, and get it. */
  private settle(playerId: number, p: Params) {
    const { settled, places } = this.view(playerId);
    if (settled) throw new GameError(409, 'bad_request');
    const house = this.spot(p.house);
    if (p.field === undefined) this.check(playerId, 'house', house, places);
    else {
      const { x, y } = this.spot(p.field);
      const field = { x, y };
      this.check(playerId, 'house', house, { ...places, field });
      this.check(playerId, 'field', field, { ...places, house });
      const { w, h } = rect('field', field);
      this.plow(playerId, Array.from({ length: w * h }, (_, i) => ({ x: x + (i % w), y: y + Math.floor(i / w) })));
      this.game.quests.skip(playerId, 'plow');
    }
    this.put(playerId, 'house', house);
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

  /** The first place for something new, or another one for what already stands. Moving and turning are free. */
  private place(playerId: number, p: Params) {
    const kind = String(p.kind);
    about(kind);
    const { places } = this.view(playerId);
    if (!(kind in places)) throw new GameError(409, 'not_built');
    if (kind === 'field') throw new GameError(409, 'bad_request');
    const spot = this.spot({ ...p, turn: p.turn ?? places[kind]?.turn });
    this.check(playerId, kind, spot, places);
    this.put(playerId, kind, spot);
    return { kind, moved: places[kind] !== null };
  }
}
