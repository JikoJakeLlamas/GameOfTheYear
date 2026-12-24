import { catalog, type Game, GameError, type Params } from './game.ts';

export type NurseryCatalog = {
  feedTimes: number; // what a baby costs, in meals of that kind
  restTimes: number; // how long its parents rest, in childhoods of that kind
  surprise: number; // how often a color comes that neither parent has
  shopColor: number; // how often a bought baby has one color of its own
  rehome: number; // part of the price a new family pays
  /** For the coat and for the markings. The first is what an animal usually looks like. */
  colors: { id: string; name: string; color?: string; rare?: boolean }[];
};
type Grown = { id: number; kind: string; fur: string; grownAt: number; restUntil: number; sick: boolean };

/** Two grown animals can have a baby. It takes the coat of one and the markings of the other. */
export class Nursery {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.breed = (id, p) => this.breed(id, p);
    game.moreActions.rehome = (id, p) => this.rehome(id, p);
  }

  /** Adds a newborn. fur is the color of the coat and of the markings. */
  born(playerId: number, kind: string, fur = 'plain plain') {
    const { name, growSeconds } = catalog.animals[kind]!;
    const at = this.game.now();
    const { lastInsertRowid } = this.game.db
      .prepare('INSERT INTO animals (player_id, kind, name, born_at, grown_at, fur) VALUES (?, ?, ?, ?, ?, ?)')
      .run(playerId, kind, name, at, at + growSeconds * 1000, fur);
    return Number(lastInsertRowid);
  }

  /** Most babies from the Market look plain. The rare colors are never sold. */
  shopFur() {
    const { colors, shopColor } = catalog.nursery;
    if (this.game.random() >= shopColor) return 'plain plain';
    const color = this.pick(colors.slice(1).filter((c) => !c.rare)).id;
    return this.game.random() < 0.5 ? `${color} plain` : `plain ${color}`;
  }

  private pick<T>(from: T[]): T {
    return from[Math.min(from.length - 1, Math.floor(this.game.random() * from.length))]!;
  }

  private find(playerId: number, id: unknown): Grown {
    const row = Number.isInteger(id)
      ? this.game.db
          .prepare('SELECT id, kind, fur, grown_at, rest_until, coalesce(until, 0) > ? AS sick FROM animals LEFT JOIN sick_animals ON animal_id = id WHERE id = ? AND animals.player_id = ?')
          .get(this.game.now(), id as number, playerId)
      : undefined;
    if (!row) throw new GameError(400, 'unknown_animal');
    return { id: Number(row.id), kind: String(row.kind), fur: String(row.fur), grownAt: Number(row.grown_at), restUntil: Number(row.rest_until), sick: Boolean(row.sick) };
  }

  private breed(playerId: number, p: Params) {
    const parents = [this.find(playerId, p.one), this.find(playerId, p.other)] as const;
    const [one, other] = parents;
    const animal = catalog.animals[one.kind]!;
    const now = this.game.now();
    if (one.id === other.id || one.kind !== other.kind || animal.gift) throw new GameError(400, 'bad_pair');
    if (parents.some((a) => a.grownAt > now)) throw new GameError(409, 'parents_too_young');
    if (parents.some((a) => a.sick)) throw new GameError(409, 'parents_ill');
    if (parents.some((a) => a.restUntil > now)) throw new GameError(409, 'parents_resting');
    const { db } = this.game;
    const { n } = db.prepare('SELECT count(*) AS n FROM animals WHERE player_id = ? AND kind = ?').get(playerId, one.kind)!;
    if (Number(n) >= this.game.ranch.places(playerId, one.kind)) throw new GameError(409, 'pen_full');
    const { feedTimes, restTimes, surprise, colors } = catalog.nursery;
    this.game.takeItem(playerId, 'feed', animal.feed * feedTimes);
    const restUntil = now + animal.growSeconds * restTimes * 1000;
    db.prepare('UPDATE animals SET rest_until = ? WHERE id IN (?, ?)').run(restUntil, one.id, other.id);
    const from = this.game.random() < 0.5 ? [one, other] : [other, one];
    const isNew = this.game.random() < surprise;
    if (one.kind === 'horse') {
      const id = this.born(playerId, one.kind);
      const coats = new Map(this.game.stable.horses(playerId).map((h) => [h.id, h.coat]));
      const coat = isNew ? this.pick(catalog.horses.coats).id : coats.get(from[0]!.id)!;
      this.game.stable.foal(playerId, id, coat);
      return { kind: one.kind, id, coat };
    }
    const genes = [from[0]!.fur.split(' ')[0]!, from[1]!.fur.split(' ')[1]!];
    if (isNew) genes[this.game.random() < 0.5 ? 0 : 1] = this.pick(colors).id;
    const fur = genes.join(' ');
    return { kind: one.kind, id: this.born(playerId, one.kind, fur), fur };
  }

  /** A family in town takes good care of it. The llama always stays. */
  private rehome(playerId: number, p: Params) {
    const { id, kind } = this.find(playerId, p.animalId);
    const { buyPrice } = catalog.animals[kind]!;
    if (!buyPrice) throw new GameError(409, 'stays_with_you');
    const { db } = this.game;
    for (const table of ['sick_animals', 'horses']) db.prepare(`DELETE FROM ${table} WHERE animal_id = ?`).run(id);
    db.prepare('DELETE FROM animals WHERE id = ?').run(id);
    const coins = Math.floor(buyPrice * catalog.nursery.rehome);
    db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(coins, playerId);
    return { kind, coins };
  }
}
