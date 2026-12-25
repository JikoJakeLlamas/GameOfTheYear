import { catalog, type Game, GameError, type Params } from './game.ts';

type Step = { name: string; price: number; wood: number };
export type RanchCatalog = {
  /** Without a barn a pen has perBarn places fewer than animals.max. more: how many places a pen has beyond that. An animal's perBarn says how many times that it gets. */
  barn: (Step & { more: number })[];
  /** ill: how often an animal falls ill, next to vet.chance. */
  fence: (Step & { ill: number })[];
};
const PARTS = ['barn', 'fence'] as const;
type Part = (typeof PARTS)[number];

export const RANCH_SCHEMA = `
CREATE TABLE IF NOT EXISTS ranches ( -- only those that were improved
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  barn INTEGER NOT NULL DEFAULT 1,
  fence INTEGER NOT NULL DEFAULT 1
) STRICT;`;

/** A new farm has no barn and no pens. Each kind of animal needs a pen of its own, and the barn makes room for more in every pen. Better fences keep them well. */
export class Ranch {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.improve = (id, p) => this.improve(id, p);
  }

  /** barn is 0 while none stands on the farm. The Construction Company builds the first one. */
  view(playerId: number): Record<Part, number> {
    const row = this.game.db.prepare('SELECT barn, fence FROM ranches WHERE player_id = ?').get(playerId);
    return { barn: this.game.layout.stands(playerId, 'barn') ? Number(row?.barn ?? 1) : 0, fence: Number(row?.fence ?? 1) };
  }

  hasPen(playerId: number, kind: string) {
    return !Object.hasOwn(catalog.buildings, kind) || this.game.layout.stands(playerId, kind);
  }

  /** How many animals of this kind fit. */
  places(playerId: number, kind: string) {
    const { max, perBarn } = catalog.animals[kind]!;
    return max + (perBarn ?? 0) * (catalog.ranch.barn[this.view(playerId).barn - 1]?.more ?? -1);
  }

  illChance(playerId: number) {
    return catalog.vet.chance * catalog.ranch.fence[this.view(playerId).fence - 1]!.ill;
  }

  /** Names the step it wants, so pressing twice never buys two. */
  private improve(playerId: number, p: Params) {
    const what = PARTS.find((part) => part === p.what);
    if (!what) throw new GameError(400, 'bad_request');
    const now = this.view(playerId);
    const step = now[what] + 1;
    if (step === 1) throw new GameError(409, 'not_built');
    const next = catalog.ranch[what][step - 1];
    if (!next) throw new GameError(409, 'best_already');
    if (p.step !== step) throw new GameError(409, 'bad_request');
    this.game.takeItem(playerId, 'wood', next.wood);
    this.game.pay(playerId, next.price);
    this.game.db.prepare(`INSERT INTO ranches (player_id, ${what}) VALUES (?, ?) ON CONFLICT DO UPDATE SET ${what} = excluded.${what}`).run(playerId, step);
    return { what, step, coins: -next.price };
  }
}
