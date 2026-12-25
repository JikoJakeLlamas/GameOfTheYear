import { catalog, type Game, GameError, type Params, validName } from './game.ts';

export type PetCatalog = {
  max: number;
  growSeconds: number;
  /** Paid with LlamaCash, once per player. With it a dog may leave the farm. Other pets never do. */
  license: { cash: number };
  /** Tricks and how many days of cuddles they take. Only the player's screen shows them. */
  tricks: Record<string, number>;
  /** What a pet may bring after its first cuddle of the day. */
  finds: Record<string, number>;
  /** cash: the price in LlamaCash, except for the coats named under premium. */
  kinds: Record<string, { name: string; baby: string; cash: number; coats: Record<string, string>; premium: Record<string, number>; names: string[] }>;
};
/** What the admin can give without LlamaCash: the license, or an ordinary puppy or kitten. */
export type Goods = 'license' | 'dog' | 'cat';
export const isGoods = (what: unknown): what is Goods => what === 'license' || what === 'dog' || what === 'cat';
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
CREATE TABLE IF NOT EXISTS pet_rules (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  llama_stays INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE TABLE IF NOT EXISTS paid_goods ( -- one row for each thing given for a payment, not counting what LlamaCash bought at once
  id INTEGER PRIMARY KEY,
  player_id INTEGER NOT NULL REFERENCES players(id),
  what TEXT NOT NULL,
  at INTEGER NOT NULL,
  used INTEGER NOT NULL DEFAULT 0 -- 1 once the pet came home
) STRICT;
CREATE INDEX IF NOT EXISTS paid_goods_player ON paid_goods (player_id);
CREATE INDEX IF NOT EXISTS pets_player ON pets (player_id);`;

/** Dogs, cats, birds and fine llamas. They need no food and never fall ill. */
export class Pets {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.adopt_pet = (id, p) => this.adopt(id, p);
    game.moreActions.buy_license = (id) => this.buyLicense(id);
    game.moreActions.cuddle = (id, p) => this.cuddle(id, p);
    game.moreActions.walk_pet = (id, p) => this.walk(id, p.pet);
    game.moreActions.walk_llama = (id, p) => this.walkLlama(id, p.follow);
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

  rules(playerId: number) {
    const row = this.game.db.prepare('SELECT llama_stays FROM pet_rules WHERE player_id = ?').get(playerId);
    const paid = Object.fromEntries(Object.keys(catalog.pets.kinds).map((kind) => [kind, isGoods(kind) ? this.waiting(playerId, kind) : 0]));
    return { llamaFollows: row?.llama_stays !== 1, licensed: this.waiting(playerId, 'license') > 0, paid };
  }

  /** How many of these were paid and not taken home yet. */
  private waiting(playerId: number, what: string) {
    return Number(this.game.db.prepare('SELECT count(*) AS n FROM paid_goods WHERE player_id = ? AND what = ? AND used = 0').get(playerId, what)!.n);
  }

  /** Only for the admin, once the payment has arrived. No action of a player leads here. */
  setPaid(playerId: number, what: Goods, on: boolean) {
    if (on ? what === 'license' && this.waiting(playerId, what) > 0 : this.waiting(playerId, what) === 0) throw new GameError(409, on ? 'already_owned' : 'nothing_here');
    if (on) this.game.db.prepare('INSERT INTO paid_goods (player_id, what, at) VALUES (?, ?, ?)').run(playerId, what, this.game.now());
    else this.game.db.prepare('DELETE FROM paid_goods WHERE id = (SELECT max(id) FROM paid_goods WHERE player_id = ? AND what = ? AND used = 0)').run(playerId, what);
    this.game.db.prepare('UPDATE players SET rev = rev + 1 WHERE id = ?').run(playerId);
  }

  private walkLlama(playerId: number, follow: unknown) {
    if (typeof follow !== 'boolean') throw new GameError(400, 'bad_request');
    this.game.db
      .prepare('INSERT INTO pet_rules (player_id, llama_stays) VALUES (?, ?) ON CONFLICT (player_id) DO UPDATE SET llama_stays = excluded.llama_stays')
      .run(playerId, follow ? 0 : 1);
    return { follow };
  }

  private buyLicense(playerId: number) {
    if (this.rules(playerId).licensed) throw new GameError(409, 'already_owned');
    this.game.wallet.spend(playerId, catalog.pets.license.cash, 'license');
    this.setPaid(playerId, 'license', true);
    return {};
  }

  /** The dog that others see next to the player in town, or null. */
  along(playerId: number): SeenPet | null {
    if (!this.rules(playerId).licensed) return null;
    const pet = this.view(playerId).find((p) => p.along && p.kind === 'dog');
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
    const { coats, cash, premium } = catalog.pets.kinds[kind]!;
    if (typeof coat !== 'string' || !Object.hasOwn(coats, coat)) throw new GameError(400, 'unknown_pet');
    const name = validName(p.name);
    if (this.view(playerId).length >= catalog.pets.max) throw new GameError(409, 'too_many_pets');
    // One that the admin gave comes first, but never as a premium pet.
    const special = Object.hasOwn(premium, coat);
    const given = !special && this.game.db.prepare('UPDATE paid_goods SET used = 1 WHERE id = (SELECT min(id) FROM paid_goods WHERE player_id = ? AND what = ? AND used = 0)').run(playerId, kind).changes === 1;
    if (!given) this.game.wallet.spend(playerId, special ? premium[coat]! : cash, `${kind}_${coat}`);
    const { lastInsertRowid } = this.game.db.prepare('INSERT INTO pets (player_id, kind, coat, name, born_at) VALUES (?, ?, ?, ?, ?)').run(playerId, kind, coat, name, this.game.now());
    this.walk(playerId, Number(lastInsertRowid));
    return { pet: Number(lastInsertRowid), name };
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
