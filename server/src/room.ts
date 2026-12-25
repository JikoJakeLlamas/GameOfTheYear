import { catalog, type Game, GameError, type Params } from './game.ts';

export type RoomCatalog = {
  w: number;
  h: number;
  perTier: { w: number; h: number }; // how much each bigger house adds
  door: { x: number; w: number }; // in the south wall. The tiles in front of it stay free
  sleep: { energy: number; hours: number };
  paintPrice: number;
  walls: string[]; // the first colors are free
  floors: string[];
  /** From this size on a house has an upper floor. Bought once, a design can be used for good. Both floors share the same tiles. */
  stairs: { tier: number; designs: { id: string; name: string; w: number; h: number; price: number }[] };
  starter: Piece[];
  /** Size in tiles, facing south. Flat things lie under others. Prices are in `items`. */
  furniture: Record<string, { w: number; h: number; flat?: boolean }>;
};
type Piece = { kind: string; x: number; y: number; turn: number }; // x and y: the north-west tile it covers
type Placed = Piece & { id: number; storey: number };
type Area = { x: number; y: number; w: number; h: number };
type Stairs = { x: number; y: number; turn: number; design: string; owned: string[] };

const meets = (a: Area, b: Area) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;

export const ROOM_SCHEMA = `
CREATE TABLE IF NOT EXISTS rooms (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  walls TEXT NOT NULL,
  floor TEXT NOT NULL,
  slept_at INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE TABLE IF NOT EXISTS furniture (
  id INTEGER PRIMARY KEY,
  player_id INTEGER NOT NULL REFERENCES players(id),
  kind TEXT NOT NULL,
  x INTEGER NOT NULL,
  y INTEGER NOT NULL,
  turn INTEGER NOT NULL -- quarter turns
) STRICT;
CREATE TABLE IF NOT EXISTS stairs (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  x INTEGER NOT NULL,
  y INTEGER NOT NULL,
  turn INTEGER NOT NULL,
  design TEXT NOT NULL,
  owned TEXT NOT NULL -- designs that were bought, as a list
) STRICT;
CREATE INDEX IF NOT EXISTS furniture_by_player ON furniture (player_id);`;

/** The inside of a player's house. */
export class Room {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.place_furniture = (id, p) => this.place(id, p);
    game.moreActions.remove_furniture = (id, p) => this.remove(id, p);
    game.moreActions.set_stairs = (id, p) => this.setStairs(id, p);
    game.moreActions.paint_room = (id, p) => this.paint(id, p);
    game.moreActions.sleep = (id) => this.sleep(id);
  }

  /** Safe to repeat. A new home comes with a few things in it. */
  moveIn(playerId: number) {
    const { walls, floors, starter } = catalog.room;
    const { changes } = this.game.db.prepare('INSERT OR IGNORE INTO rooms (player_id, walls, floor) VALUES (?, ?, ?)').run(playerId, walls[0]!, floors[0]!);
    if (changes) for (const piece of starter) this.put(playerId, piece);
  }

  view(playerId: number) {
    const row = this.game.db.prepare('SELECT walls, floor, slept_at FROM rooms WHERE player_id = ?').get(playerId)!;
    const plain = (storey: number) => this.pieces(playerId, storey).map(({ kind, x, y, turn }) => ({ kind, x, y, turn }));
    return {
      walls: String(row.walls),
      floor: String(row.floor),
      sleepAt: Number(row.slept_at) + catalog.room.sleep.hours * 3_600_000, // when the player can sleep again
      furniture: plain(1),
      upstairs: plain(2),
      stairs: this.stairs(playerId),
    };
  }

  private pieces(playerId: number, storey?: number): Placed[] {
    return this.game.db
      .prepare('SELECT id, kind, x, y, turn, storey FROM furniture WHERE player_id = ? ORDER BY id')
      .all(playerId)
      .map((r) => ({ id: Number(r.id), kind: String(r.kind), x: Number(r.x), y: Number(r.y), turn: Number(r.turn), storey: Number(r.storey) }))
      .filter((piece) => storey === undefined || piece.storey === storey);
  }

  private put(playerId: number, { kind, x, y, turn }: Piece, storey = 1) {
    this.game.db.prepare('INSERT INTO furniture (player_id, kind, x, y, turn, storey) VALUES (?, ?, ?, ?, ?, ?)').run(playerId, kind, x, y, turn, storey);
  }

  private area({ kind, x, y, turn }: Piece): Area {
    const { w, h } = catalog.room.furniture[kind]!;
    return turn % 2 ? { x, y, w: h, h: w } : { x, y, w, h };
  }

  /** Null in a house without an upper floor, or when no place was free yet. New stairs find a place by themselves. */
  private stairs(playerId: number): Stairs | null {
    const { tier, designs } = catalog.room.stairs;
    if (this.game.homes.view(playerId).tier < tier) return null;
    const row = this.game.db.prepare('SELECT x, y, turn, design, owned FROM stairs WHERE player_id = ?').get(playerId);
    if (row) return { x: Number(row.x), y: Number(row.y), turn: Number(row.turn), design: String(row.design), owned: JSON.parse(String(row.owned)) };
    const { w, h } = this.game.homes.room(playerId);
    const design = designs[0]!.id;
    for (const turn of [1, 3, 0, 2])
      for (let y = 0; y < h; y++)
        for (let x = w - 1; x >= 0; x--)
          if (!this.stairsProblem(playerId, { x, y, turn, design })) {
            this.game.db.prepare("INSERT INTO stairs (player_id, x, y, turn, design, owned) VALUES (?, ?, ?, ?, ?, '[]')").run(playerId, x, y, turn, design);
            return { x, y, turn, design, owned: [] };
          }
    return null;
  }

  /** What the stairs cover on both floors, the tiles before the first step, and the tile where people come out upstairs. */
  private stairsAreas(playerId: number, { x, y, turn, design }: Omit<Stairs, 'owned'>) {
    const room = this.game.homes.room(playerId);
    const size = catalog.room.stairs.designs.find((d) => d.id === design)!;
    const [w, h] = turn % 2 ? [size.h, size.w] : [size.w, size.h];
    const steps = { x, y, w, h };
    const foot = [{ x, y: y + h, w, h: 1 }, { x: x - 1, y, w: 1, h }, { x, y: y - 1, w, h: 1 }, { x: x + w, y, w: 1, h }][turn]!;
    // Straight on from the last step, or to a side when a wall is there.
    const one = (tx: number, ty: number) => ({ x: tx, y: ty, w: 1, h: 1 });
    const landings = [
      [one(x, y - 1), one(x + w, y), one(x - 1, y)],
      [one(x + w, y), one(x + w - 1, y + h), one(x + w - 1, y - 1)],
      [one(x + w - 1, y + h), one(x + w, y + h - 1), one(x - 1, y + h - 1)],
      [one(x - 1, y + h - 1), one(x, y + h), one(x, y - 1)],
    ][turn]!;
    const inside = (a: Area) => a.x >= 0 && a.y >= 0 && a.x + a.w <= room.w && a.y + a.h <= room.h;
    return { steps, foot, landing: landings.find(inside)!, fits: inside(steps) && inside(foot) };
  }

  private stairsProblem(playerId: number, place: Omit<Stairs, 'owned'>): string | null {
    const { steps, foot, landing, fits } = this.stairsAreas(playerId, place);
    if (!fits) return 'bad_tile';
    const { door, h } = this.game.homes.room(playerId);
    if (meets(steps, { x: door.x, y: h - 1, w: door.w, h: 1 })) return 'blocks_door';
    const taken = this.pieces(playerId).some((piece) => {
      const area = this.area(piece);
      const flat = Boolean(catalog.room.furniture[piece.kind]!.flat);
      return meets(steps, area) || (!flat && meets(piece.storey === 1 ? foot : landing, area));
    });
    return taken ? 'tile_occupied' : null;
  }

  /** Moves the stairs, changes their design, or both. */
  private setStairs(playerId: number, p: Params) {
    const { tier, designs } = catalog.room.stairs;
    const { x, y, turn } = p;
    const design = designs.find((d) => d.id === p.design);
    if (this.game.homes.view(playerId).tier < tier) throw new GameError(409, 'no_upstairs');
    if (!design) throw new GameError(400, 'unknown_design');
    if (![x, y, turn].every(Number.isInteger) || (turn as number) < 0 || (turn as number) > 3) throw new GameError(400, 'bad_tile');
    const place = { x: x as number, y: y as number, turn: turn as number, design: design.id };
    const problem = this.stairsProblem(playerId, place);
    if (problem) throw new GameError(problem === 'bad_tile' ? 400 : 409, problem);
    const owned = this.stairs(playerId)?.owned ?? [];
    const price = owned.includes(design.id) ? 0 : design.price;
    if (price) {
      this.game.pay(playerId, price);
      owned.push(design.id);
    }
    this.game.db.prepare('INSERT OR REPLACE INTO stairs (player_id, x, y, turn, design, owned) VALUES (?, ?, ?, ?, ?, ?)').run(playerId, place.x, place.y, place.turn, design.id, JSON.stringify(owned));
    return { design: design.id, coins: -price };
  }

  /** Things come from the bag. The shop fills it. */
  private place(playerId: number, p: Params) {
    const { kind, x, y, turn, storey = 1 } = p;
    const { furniture } = catalog.room;
    const { w, h, door } = this.game.homes.room(playerId);
    if (typeof kind !== 'string' || !Object.hasOwn(furniture, kind)) throw new GameError(400, 'unknown_furniture');
    if (![x, y, turn].every(Number.isInteger) || (turn as number) < 0 || (turn as number) > 3) throw new GameError(400, 'bad_tile');
    if (storey !== 1 && storey !== 2) throw new GameError(400, 'bad_tile');
    const stairs = this.stairs(playerId);
    if (storey === 2 && !stairs) throw new GameError(409, 'no_upstairs');
    const piece = { kind, x: x as number, y: y as number, turn: turn as number };
    const area = this.area(piece);
    const { flat } = furniture[kind];
    if (area.x < 0 || area.y < 0 || area.x + area.w > w || area.y + area.h > h) throw new GameError(400, 'bad_tile');
    if (storey === 1 && !flat && meets(area, { x: door.x, y: h - 1, w: door.w, h: 1 })) throw new GameError(409, 'blocks_door');
    if (stairs) {
      const { steps, foot, landing } = this.stairsAreas(playerId, stairs);
      if (meets(area, steps)) throw new GameError(409, 'tile_occupied');
      if (!flat && meets(area, storey === 1 ? foot : landing)) throw new GameError(409, 'blocks_stairs');
    }
    if (this.pieces(playerId, storey).some((other) => Boolean(furniture[other.kind]?.flat) === Boolean(flat) && meets(area, this.area(other)))) throw new GameError(409, 'tile_occupied');
    this.game.takeItem(playerId, kind, 1);
    this.put(playerId, piece, storey);
    return { kind };
  }

  /** Puts what stands on this tile back into the bag. A rug comes last. */
  private remove(playerId: number, p: Params) {
    const { x, y, storey = 1 } = p;
    if (!Number.isInteger(x) || !Number.isInteger(y)) throw new GameError(400, 'bad_tile');
    if (storey !== 1 && storey !== 2) throw new GameError(400, 'bad_tile');
    const here = this.pieces(playerId, storey).filter((piece) => {
      const a = this.area(piece);
      return (x as number) >= a.x && (x as number) < a.x + a.w && (y as number) >= a.y && (y as number) < a.y + a.h;
    });
    const piece = here.find((f) => !catalog.room.furniture[f.kind]!.flat) ?? here[0];
    if (!piece) throw new GameError(409, 'nothing_here');
    this.game.db.prepare('DELETE FROM furniture WHERE id = ?').run(piece.id);
    this.game.addItem(playerId, piece.kind, 1);
    return { kind: piece.kind, x: piece.x, y: piece.y, turn: piece.turn };
  }

  private paint(playerId: number, p: Params) {
    const { walls, floor } = p;
    const { room } = catalog;
    if (typeof walls !== 'string' || typeof floor !== 'string' || !room.walls.includes(walls) || !room.floors.includes(floor)) throw new GameError(400, 'bad_color');
    const now = this.view(playerId);
    if (now.walls === walls && now.floor === floor) throw new GameError(409, 'same_color');
    this.game.pay(playerId, room.paintPrice);
    this.game.db.prepare('UPDATE rooms SET walls = ?, floor = ? WHERE player_id = ?').run(walls, floor, playerId);
    return { coins: -room.paintPrice };
  }

  private sleep(playerId: number) {
    if (!this.pieces(playerId).some((f) => f.kind === 'bed')) throw new GameError(409, 'no_bed');
    if (this.game.now() < this.view(playerId).sleepAt) throw new GameError(409, 'not_sleepy');
    const energy = this.game.eat(playerId, this.game.homes.sleepEnergy(playerId));
    this.game.db.prepare('UPDATE rooms SET slept_at = ? WHERE player_id = ?').run(this.game.now(), playerId);
    return { energy };
  }
}
