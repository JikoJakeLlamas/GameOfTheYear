import { catalog, type Game, GameError, type Params, validName } from './game.ts';

export type PetCatalog = {
  max: number;
  growSeconds: number;
  /** Tricks and how many days of cuddles they take. Only the player's screen shows them. */
  tricks: Record<string, number>;
  /** What a pet may bring after its first cuddle of the day. */
  finds: Record<string, number>;
  kinds: Record<string, { name: string; baby: string; price: number; coats: Record<string, string>; names: string[] }>;
};
/** What other players may see. The name stays private: free text is never passed between players. */
export type SeenPet = { kind: string; coat: string; bornAt: number; grownAt: number };

export const PETS_SCHEMA = `
CREATE TABLE IF NOT EXISTS pets (
  id INTEGER PRIMARY KEY,
  player_id INTEGER NOT NULL REFERENCES players(id),
  kind TEXT NOT NULL,
  coat TEXT NOT NULL,
  name TEXT NOT NULL,
  born_at INTEGER NOT NULL,
  bond INTEGER NOT NULL DEFAULT 0, -- days with a cuddle
  cuddled_at INTEGER NOT NULL DEFAULT 0,
  along INTEGER NOT NULL DEFAULT 0 -- comes with the player, at most one at a time
) STRICT;
CREATE INDEX IF NOT EXISTS pets_player ON pets (player_id);`;

/** Dogs and cats. They need no food and never fall ill. */
export class Pets {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.adopt_pet = (id, p) => this.adopt(id, p);
    game.moreActions.cuddle = (id, p) => this.cuddle(id, p);
    game.moreActions.walk_pet = (id, p) => this.walk(id, p.pet);
    game.moreActions.name_pet = (id, p) => this.rename(id, p);
  }

  /** cuddleAt: when the next cuddle counts. */
  view(playerId: number) {
    const today = this.game.dayStart();
    return this.game.db.prepare('SELECT * FROM pets WHERE player_id = ? ORDER BY id').all(playerId).map((r) => ({
      id: Number(r.id),
      kind: String(r.kind),
      coat: String(r.coat),
      name: String(r.name),
      bornAt: Number(r.born_at),
      grownAt: Number(r.born_at) + catalog.pets.growSeconds * 1000,
      bond: Number(r.bond),
      cuddleAt: Number(r.cuddled_at) >= today ? today + 86_400_000 : 0,
      along: r.along === 1,
    }));
  }

  private seen({ kind, coat, bornAt, grownAt }: SeenPet): SeenPet {
    return { kind, coat, bornAt, grownAt };
  }

  /** All of them, for visitors. */
  atHome(playerId: number): SeenPet[] {
    return this.view(playerId).map(this.seen);
  }

  /** The one that walks with the player, or null. */
  along(playerId: number): SeenPet | null {
    const pet = this.view(playerId).find((p) => p.along);
    return pet ? this.seen(pet) : null;
  }

  private mine(playerId: number, petId: unknown) {
    const pet = this.view(playerId).find((p) => p.id === petId);
    if (!pet) throw new GameError(400, 'unknown_pet');
    return pet;
  }

  private adopt(playerId: number, p: Params) {
    const { kind, coat } = p;
    if (typeof kind !== 'string' || !Object.hasOwn(catalog.pets.kinds, kind)) throw new GameError(400, 'unknown_pet');
    const { price, coats } = catalog.pets.kinds[kind]!;
    if (typeof coat !== 'string' || !Object.hasOwn(coats, coat)) throw new GameError(400, 'unknown_pet');
    const name = validName(p.name);
    if (this.view(playerId).length >= catalog.pets.max) throw new GameError(409, 'too_many_pets');
    this.game.pay(playerId, price);
    const { lastInsertRowid } = this.game.db.prepare('INSERT INTO pets (player_id, kind, coat, name, born_at) VALUES (?, ?, ?, ?, ?)').run(playerId, kind, coat, name, this.game.now());
    this.walk(playerId, Number(lastInsertRowid));
    return { pet: Number(lastInsertRowid), name, coins: -price };
  }

  /** Once a day it makes the two better friends, and the pet brings something it found. */
  private cuddle(playerId: number, p: Params) {
    const pet = this.mine(playerId, p.pet);
    if (pet.cuddleAt) throw new GameError(409, 'cuddled_today');
    this.game.db.prepare('UPDATE pets SET bond = bond + 1, cuddled_at = ? WHERE id = ?').run(this.game.now(), pet.id);
    const finds = Object.entries(catalog.pets.finds);
    const [item, qty] = finds[Math.floor(this.game.random() * finds.length)]!;
    this.game.addItem(playerId, item, qty);
    const learned = Object.keys(catalog.pets.tricks).find((trick) => catalog.pets.tricks[trick] === pet.bond + 1) ?? null;
    return { name: pet.name, item, qty, learned };
  }

  /** Takes one along, or leaves all at home with null. */
  private walk(playerId: number, petId: unknown) {
    if (petId !== null) this.mine(playerId, petId);
    this.game.db.prepare('UPDATE pets SET along = (id = ?) WHERE player_id = ?').run(petId === null ? 0 : (petId as number), playerId);
    return {};
  }

  private rename(playerId: number, p: Params) {
    const pet = this.mine(playerId, p.pet);
    const name = validName(p.name);
    this.game.db.prepare('UPDATE pets SET name = ? WHERE id = ?').run(name, pet.id);
    return { name };
  }
}
