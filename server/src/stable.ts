import { catalog, type Game, GameError, type Params } from './game.ts';
import type { Vehicle } from './garage.ts';

export type HorseCatalog = {
  /** How many times as fast as walking. */
  speed: number;
  cargo: number; // how many things of an order it carries
  coats: { id: string; name: string; color: string }[];
  coatPrice: number;
  clothPrice: number;
};
type Horse = { id: number; coat: string; cloth: number };

export const STABLE_SCHEMA = `
CREATE TABLE IF NOT EXISTS horses ( -- only those that were groomed or ridden
  animal_id INTEGER PRIMARY KEY REFERENCES animals(id),
  player_id INTEGER NOT NULL REFERENCES players(id),
  coat TEXT NOT NULL,
  cloth INTEGER NOT NULL,            -- a place in the colors of the Vehicle Shop
  riding INTEGER NOT NULL DEFAULT 0  -- at most one, and then no vehicle either
) STRICT;
CREATE INDEX IF NOT EXISTS horses_by_player ON horses (player_id);`;

const BLUE = 1;

/** Grown horses carry their owner. Each has a coat and a saddle cloth of its own. */
export class Stable {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.groom = (id, p) => this.groom(id, p);
  }

  /** Foals are born in different coats, so a second horse does not look like the first. */
  horses(playerId: number): Horse[] {
    return this.game.db
      .prepare("SELECT id, coat, cloth FROM animals LEFT JOIN horses ON animal_id = id WHERE animals.player_id = ? AND kind = 'horse' ORDER BY id")
      .all(playerId)
      .map(({ id, coat, cloth }) => ({
        id: Number(id),
        coat: coat === null ? catalog.horses.coats[Number(id) % catalog.horses.coats.length]!.id : String(coat),
        cloth: cloth === null ? BLUE : Number(cloth),
      }));
  }

  /** The horse under the player, or null. One that falls ill puts its rider down. */
  ridden(playerId: number): Horse | null {
    const row = this.game.db
      .prepare('SELECT animal_id FROM horses WHERE player_id = ? AND riding = 1 AND NOT EXISTS (SELECT 1 FROM sick_animals s WHERE s.animal_id = horses.animal_id AND until > ?)')
      .get(playerId, this.game.now());
    return row ? this.find(playerId, Number(row.animal_id)) : null;
  }

  /** What everyone sees. The color says both the coat and the cloth. */
  look(playerId: number): Vehicle | null {
    const horse = this.ridden(playerId);
    return horse && { kind: 'horse', color: `${horse.coat} ${horse.cloth}` };
  }

  mount(playerId: number, animalId: unknown) {
    const horse = this.find(playerId, animalId);
    const { db } = this.game;
    const now = this.game.now();
    const { grown_at: grownAt } = db.prepare('SELECT grown_at FROM animals WHERE id = ?').get(horse.id)!;
    if (now < Number(grownAt)) throw new GameError(409, 'too_young');
    if (db.prepare('SELECT 1 FROM sick_animals WHERE animal_id = ? AND until > ?').get(horse.id, now)) throw new GameError(409, 'too_sick_to_ride');
    this.dismount(playerId);
    this.save(playerId, horse);
    db.prepare('UPDATE horses SET riding = 1 WHERE animal_id = ?').run(horse.id);
  }

  dismount(playerId: number) {
    this.game.db.prepare('UPDATE horses SET riding = 0 WHERE player_id = ?').run(playerId);
  }

  private find(playerId: number, animalId: unknown): Horse {
    const horse = this.horses(playerId).find((h) => h.id === animalId);
    if (!horse) throw new GameError(400, 'unknown_animal');
    return horse;
  }

  /** A newborn with the coat it got from its parents. */
  foal(playerId: number, id: number, coat: string) {
    this.save(playerId, { id, coat, cloth: BLUE });
  }

  private save(playerId: number, { id, coat, cloth }: Horse) {
    this.game.db
      .prepare('INSERT INTO horses (animal_id, player_id, coat, cloth) VALUES (?, ?, ?, ?) ON CONFLICT DO UPDATE SET coat = excluded.coat, cloth = excluded.cloth')
      .run(id, playerId, coat, cloth);
  }

  /** Pays only for what changes. */
  private groom(playerId: number, p: Params) {
    const horse = this.find(playerId, p.animalId);
    const { coat, cloth } = p;
    const { coats, coatPrice, clothPrice } = catalog.horses;
    if (!coats.some((c) => c.id === coat) || !Number.isInteger(cloth) || !catalog.vehicles.colors[cloth as number]) throw new GameError(400, 'bad_color');
    const price = (coat === horse.coat ? 0 : coatPrice) + (cloth === horse.cloth ? 0 : clothPrice);
    if (!price) throw new GameError(409, 'same_color');
    this.game.pay(playerId, price);
    this.save(playerId, { id: horse.id, coat: coat as string, cloth: cloth as number });
    return { coins: -price };
  }
}
