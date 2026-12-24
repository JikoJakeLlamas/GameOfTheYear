import { catalog, type Game, GameError, type Params } from './game.ts';

export type BazaarCatalog = {
  offers: number; // how many one player can have on their stall
  most: number; // of one item in an offer
  hours: number; // then what nobody bought waits to be taken back
  perDay: number; // how many offers one player can buy in a day
  priceUp: number; // the highest price, as a multiple of what the Market pays
};

export const BAZAAR_SCHEMA = `
CREATE TABLE IF NOT EXISTS bazaar_offers (
  id INTEGER PRIMARY KEY AUTOINCREMENT, -- never used again, so an old list cannot lead to another offer
  seller INTEGER NOT NULL REFERENCES players(id),
  item TEXT NOT NULL,
  qty INTEGER NOT NULL,
  price INTEGER NOT NULL, -- for one
  ends_at INTEGER NOT NULL,
  sold_at INTEGER -- NULL until someone buys it. The coins wait here for the seller
) STRICT;
CREATE INDEX IF NOT EXISTS bazaar_by_seller ON bazaar_offers (seller);
CREATE INDEX IF NOT EXISTS bazaar_open ON bazaar_offers (item, price) WHERE sold_at IS NULL;
CREATE TABLE IF NOT EXISTS bazaar_days (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  day INTEGER NOT NULL,
  bought INTEGER NOT NULL
) STRICT;`;

const SHOWN = 30;
/** Offers ?1 can buy at the time ?2: not their own, not from someone they hid or who hid them, not from a suspended player. */
const OPEN = `FROM bazaar_offers o JOIN players p ON p.id = o.seller
  WHERE o.sold_at IS NULL AND o.ends_at > ?2 AND o.seller <> ?1 AND p.suspended_reason IS NULL
  AND NOT EXISTS (SELECT 1 FROM hidden_players WHERE (player_id = ?1 AND hidden_id = o.seller) OR (player_id = o.seller AND hidden_id = ?1))`;

/**
 * Players sell to each other, also while the seller is away. Goods leave the bag when they go on the stall.
 * The price stays between what the Market pays and a fixed multiple of it, and buying is limited per day,
 * so this is a poor way to move coins from one account to another.
 */
export class Bazaar {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.offer = (id, p) => this.offer(id, p);
    game.moreActions.buy_offer = (id, p) => this.buy(id, p.offer);
    game.moreActions.take_back = (id, p) => this.takeBack(id, p.offer);
    game.moreActions.take_earnings = (id) => this.takeEarnings(id);
    game.beforeDelete.push((id) => {
      game.db.prepare('DELETE FROM bazaar_offers WHERE seller = ?').run(id);
      game.db.prepare('DELETE FROM bazaar_days WHERE player_id = ?').run(id);
    });
  }

  /** A player's own stall. */
  view(playerId: number) {
    return {
      stall: this.game.db
        .prepare('SELECT id, item, qty, price, ends_at AS endsAt, sold_at IS NOT NULL AS sold FROM bazaar_offers WHERE seller = ? ORDER BY sold_at IS NULL, id')
        .all(playerId)
        .map((r) => Object.assign({ ...r }, { sold: r.sold === 1 })),
      left: catalog.bazaar.perDay - this.boughtToday(playerId),
      open: this.game.guideDone(playerId), // newcomers learn the game first
    };
  }

  /** How many offers were sold and still have coins waiting. */
  sold(playerId: number) {
    return Number(this.game.db.prepare('SELECT count(*) AS n FROM bazaar_offers WHERE seller = ? AND sold_at IS NOT NULL').get(playerId)!.n);
  }

  /** Whether anything is on the stall, sold or not. */
  hasStall(playerId: number) {
    return Boolean(this.game.db.prepare('SELECT 1 FROM bazaar_offers WHERE seller = ?').get(playerId));
  }

  /** What others sell: the kinds, and the newest offers, or the cheapest of one kind. */
  browse(playerId: number, query: URLSearchParams) {
    const { db } = this.game;
    const now = this.game.now();
    const item = query.get('item') ?? '';
    const offers = item
      ? db.prepare(`SELECT o.id, p.name AS seller, o.item, o.qty, o.price ${OPEN} AND o.item = ?3 ORDER BY o.price, o.id LIMIT ?4`).all(playerId, now, item, SHOWN)
      : db.prepare(`SELECT o.id, p.name AS seller, o.item, o.qty, o.price ${OPEN} ORDER BY o.id DESC LIMIT ?3`).all(playerId, now, SHOWN);
    return {
      item,
      kinds: db.prepare(`SELECT o.item, count(*) AS offers ${OPEN} GROUP BY o.item ORDER BY o.item`).all(playerId, now).map((r) => ({ ...r })),
      offers: offers.map((r) => ({ ...r })),
    };
  }

  private boughtToday(playerId: number) {
    const row = this.game.db.prepare('SELECT day, bought FROM bazaar_days WHERE player_id = ?').get(playerId);
    return row?.day === this.game.dayStart() ? Number(row.bought) : 0;
  }

  private offer(playerId: number, { item, qty, price }: Params) {
    const { offers, most, hours, priceUp } = catalog.bazaar;
    const worth = typeof item === 'string' && Object.hasOwn(catalog.items, item) ? catalog.items[item]!.sellPrice : undefined;
    if (worth === undefined) throw new GameError(400, 'not_traded');
    if (!Number.isInteger(qty) || (qty as number) < 1 || (qty as number) > most) throw new GameError(400, 'bad_quantity');
    if (!Number.isInteger(price) || (price as number) < worth || (price as number) > worth * priceUp) throw new GameError(400, 'bad_price');
    if (!this.game.guideDone(playerId)) throw new GameError(409, 'finish_guide_first');
    const { n } = this.game.db.prepare('SELECT count(*) AS n FROM bazaar_offers WHERE seller = ?').get(playerId)!;
    if (Number(n) >= offers) throw new GameError(409, 'stall_full');
    this.game.takeItem(playerId, item as string, qty as number);
    this.game.db
      .prepare('INSERT INTO bazaar_offers (seller, item, qty, price, ends_at) VALUES (?, ?, ?, ?, ?)')
      .run(playerId, item as string, qty as number, price as number, this.game.now() + hours * 3_600_000);
    return { item, qty };
  }

  private buy(playerId: number, offer: Params[string]) {
    const { db } = this.game;
    if (!Number.isSafeInteger(offer)) throw new GameError(400, 'bad_request');
    if (!this.game.guideDone(playerId)) throw new GameError(409, 'finish_guide_first');
    const bought = this.boughtToday(playerId);
    if (bought >= catalog.bazaar.perDay) throw new GameError(409, 'bought_enough');
    const row = db.prepare(`SELECT o.seller, o.item, o.qty, o.price ${OPEN} AND o.id = ?3`).get(playerId, this.game.now(), offer as number);
    if (!row) throw new GameError(409, 'offer_gone');
    const [item, qty, coins] = [String(row.item), Number(row.qty), Number(row.qty) * Number(row.price)];
    this.game.pay(playerId, coins);
    this.game.addItem(playerId, item, qty);
    db.prepare('UPDATE bazaar_offers SET sold_at = ? WHERE id = ?').run(this.game.now(), offer as number);
    db.prepare('INSERT OR REPLACE INTO bazaar_days (player_id, day, bought) VALUES (?, ?, ?)').run(playerId, this.game.dayStart(), bought + 1);
    db.prepare('UPDATE players SET rev = rev + 1 WHERE id = ?').run(row.seller!);
    return { item, qty, coins };
  }

  private takeBack(playerId: number, offer: Params[string]) {
    if (!Number.isSafeInteger(offer)) throw new GameError(400, 'bad_request');
    const row = this.game.db.prepare('DELETE FROM bazaar_offers WHERE id = ? AND seller = ? AND sold_at IS NULL RETURNING item, qty').get(offer as number, playerId);
    if (!row) throw new GameError(409, 'offer_gone');
    this.game.addItem(playerId, String(row.item), Number(row.qty));
    return { item: String(row.item), qty: Number(row.qty) };
  }

  private takeEarnings(playerId: number) {
    const sold = this.game.db.prepare('DELETE FROM bazaar_offers WHERE seller = ? AND sold_at IS NOT NULL RETURNING qty * price AS coins').all(playerId);
    if (!sold.length) throw new GameError(409, 'nothing_to_collect');
    const coins = sold.reduce((sum, r) => sum + Number(r.coins), 0);
    this.game.db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(coins, playerId);
    return { coins };
  }
}
