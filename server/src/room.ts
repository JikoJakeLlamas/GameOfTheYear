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
  starter: Piece[];
  /** Size in tiles, facing south. Flat things lie under others. Prices are in `items`. */
  furniture: Record<string, { w: number; h: number; flat?: boolean }>;
};
type Piece = { kind: string; x: number; y: number; turn: number }; // x and y: the north-west tile it covers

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
CREATE INDEX IF NOT EXISTS furniture_by_player ON furniture (player_id);`;

/** The inside of a player's house. */
export class Room {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.place_furniture = (id, p) => this.place(id, p);
    game.moreActions.remove_furniture = (id, p) => this.remove(id, p);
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
    return {
      walls: String(row.walls),
      floor: String(row.floor),
      sleepAt: Number(row.slept_at) + catalog.room.sleep.hours * 3_600_000, // when the player can sleep again
      furniture: this.pieces(playerId).map(({ id: _, ...piece }) => piece),
    };
  }

  private pieces(playerId: number) {
    return this.game.db
      .prepare('SELECT id, kind, x, y, turn FROM furniture WHERE player_id = ? ORDER BY id')
      .all(playerId)
      .map((r) => ({ id: Number(r.id), kind: String(r.kind), x: Number(r.x), y: Number(r.y), turn: Number(r.turn) }));
  }

  private put(playerId: number, { kind, x, y, turn }: Piece) {
    this.game.db.prepare('INSERT INTO furniture (player_id, kind, x, y, turn) VALUES (?, ?, ?, ?, ?)').run(playerId, kind, x, y, turn);
  }

  private area({ kind, x, y, turn }: Piece) {
    const { w, h } = catalog.room.furniture[kind]!;
    return turn % 2 ? { x, y, w: h, h: w } : { x, y, w, h };
  }

  /** Things come from the bag. The shop fills it. */
  private place(playerId: number, p: Params) {
    const { kind, x, y, turn } = p;
    const { furniture } = catalog.room;
    const { w, h, door } = this.game.homes.room(playerId);
    if (typeof kind !== 'string' || !Object.hasOwn(furniture, kind)) throw new GameError(400, 'unknown_furniture');
    if (![x, y, turn].every(Number.isInteger) || (turn as number) < 0 || (turn as number) > 3) throw new GameError(400, 'bad_tile');
    const piece = { kind, x: x as number, y: y as number, turn: turn as number };
    const area = this.area(piece);
    const { flat } = furniture[kind];
    if (area.x < 0 || area.y < 0 || area.x + area.w > w || area.y + area.h > h) throw new GameError(400, 'bad_tile');
    const meets = (a: { x: number; y: number; w: number; h: number }) => area.x < a.x + a.w && a.x < area.x + area.w && area.y < a.y + a.h && a.y < area.y + area.h;
    if (!flat && meets({ x: door.x, y: h - 1, w: door.w, h: 1 })) throw new GameError(409, 'blocks_door');
    if (this.pieces(playerId).some((other) => Boolean(furniture[other.kind]?.flat) === Boolean(flat) && meets(this.area(other)))) throw new GameError(409, 'tile_occupied');
    this.game.takeItem(playerId, kind, 1);
    this.put(playerId, piece);
    return { kind };
  }

  /** Puts what stands on this tile back into the bag. A rug comes last. */
  private remove(playerId: number, p: Params) {
    const { x, y } = p;
    if (!Number.isInteger(x) || !Number.isInteger(y)) throw new GameError(400, 'bad_tile');
    const here = this.pieces(playerId).filter((piece) => {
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
