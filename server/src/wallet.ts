import { randomUUID } from 'node:crypto';
import { catalog, type Game, GameError, type Params } from './game.ts';
import { Limiter } from './limiter.ts';
import type { Payments } from './payments.ts';

export type CashCatalog = { packs: number[] };

export const WALLET_SCHEMA = `
CREATE TABLE IF NOT EXISTS cash ( -- every LlamaCash that came or went. The sum is what a player has
  id INTEGER PRIMARY KEY,
  player_id INTEGER NOT NULL REFERENCES players(id),
  amount INTEGER NOT NULL,
  what TEXT NOT NULL, -- topup, admin, license, or a pet such as dog_husky
  at INTEGER NOT NULL
) STRICT;
CREATE INDEX IF NOT EXISTS cash_player ON cash (player_id);
CREATE TABLE IF NOT EXISTS topups (
  id INTEGER PRIMARY KEY,
  player_id INTEGER NOT NULL, -- kept as a bare number after the player is erased: a record of real money
  reference TEXT NOT NULL UNIQUE, -- also shown on the payment page
  pesos INTEGER NOT NULL,
  session TEXT UNIQUE, -- the payment page
  payment TEXT UNIQUE, -- set once it is paid
  opened_at INTEGER NOT NULL,
  paid_at INTEGER
) STRICT;
CREATE INDEX IF NOT EXISTS topups_player ON topups (player_id);`;

const LOOK_BACK_MS = 3 * 86_400_000;

/** LlamaCash: bought with real money, one for each peso. Coins of the game are something else and never turn into it. */
export class Wallet {
  private game: Game;
  private payments: Payments | null = null;
  private opened: Limiter;

  constructor(game: Game) {
    this.game = game;
    this.opened = new Limiter(10, 3_600_000, game.now);
  }

  /** Without this nothing can be bought. */
  use(payments: Payments | null) {
    this.payments = payments;
  }

  balance(playerId: number) {
    return Number(this.game.db.prepare('SELECT coalesce(sum(amount), 0) AS n FROM cash WHERE player_id = ?').get(playerId)!.n);
  }

  view(playerId: number) {
    return {
      cash: this.balance(playerId),
      open: this.payments !== null,
      test: this.payments?.test === true,
      history: this.game.db.prepare('SELECT amount, what, at FROM cash WHERE player_id = ? ORDER BY id DESC LIMIT 30').all(playerId).map((r) => ({ ...r })),
    };
  }

  private add(playerId: number, amount: number, what: string) {
    this.game.db.prepare('INSERT INTO cash (player_id, amount, what, at) VALUES (?, ?, ?, ?)').run(playerId, amount, what, this.game.now());
    this.game.db.prepare('UPDATE players SET rev = rev + 1 WHERE id = ?').run(playerId);
  }

  /** Call only inside a transaction. */
  spend(playerId: number, amount: number, what: string) {
    if (this.balance(playerId) < amount) throw new GameError(409, 'not_enough_cash');
    this.add(playerId, -amount, what);
  }

  /** Only for the admin: a payment made another way, or taking back what was refunded. That may leave a debt. Call only inside a transaction. */
  adjust(playerId: number, amount: unknown) {
    if (!Number.isInteger(amount) || amount === 0 || Math.abs(amount as number) > 100_000) throw new GameError(400, 'bad_request');
    this.add(playerId, amount as number, 'admin');
  }

  /** Starts a top-up and gives the address of the page to pay on. */
  async topUp(playerId: number, body: Params, home: string) {
    const { payments, game } = this;
    if (!payments) throw new GameError(424, 'topup_closed');
    const { pesos } = body;
    if (!Number.isInteger(pesos) || !catalog.cash.packs.includes(pesos as number)) throw new GameError(400, 'bad_request');
    // A guest farm disappears with the phone, and what was paid would be lost with it.
    if (!game.db.prepare('SELECT 1 FROM identities WHERE player_id = ?').get(playerId)) throw new GameError(409, 'save_farm_first');
    if (this.opened.blocked(String(playerId))) throw new GameError(429, 'too_many_tries');
    this.opened.add(String(playerId));
    const reference = randomUUID();
    const { lastInsertRowid } = game.db.prepare('INSERT INTO topups (player_id, reference, pesos, opened_at) VALUES (?, ?, ?, ?)').run(playerId, reference, pesos as number, game.now());
    try {
      const { session, url } = await payments.open({ reference, pesos: pesos as number, backTo: `${home}/paid` });
      game.db.prepare('UPDATE topups SET session = ? WHERE id = ?').run(session, lastInsertRowid);
      return { url, pesos };
    } catch (e) {
      console.error('Top-up could not start:', e instanceof Error ? e.message : e);
      throw new GameError(424, 'payment_unavailable');
    }
  }

  /** Asks the payment company about one page, and gives the LlamaCash exactly once if it is paid. Returns the player and what they got. */
  async settle(session: string): Promise<{ player: number; got: number } | null> {
    const row = this.game.db.prepare('SELECT id, player_id, pesos FROM topups WHERE session = ? AND payment IS NULL').get(session);
    if (!row || !this.payments) return null;
    const receipt = await this.payments.look(session);
    if (!receipt.paid) return null;
    if (receipt.pesos !== Number(row.pesos)) {
      console.error(`Top-up ${row.id}: ${receipt.pesos} pesos arrived instead of ${row.pesos}. Nothing was given; look at it by hand.`);
      return null;
    }
    const player = Number(row.player_id);
    return this.game.transaction(() => {
      // While we were asking, a message or another look may have settled it.
      if (this.game.db.prepare('UPDATE topups SET payment = ?, paid_at = ? WHERE id = ? AND payment IS NULL').run(receipt.payment, this.game.now(), row.id).changes !== 1) return null;
      if (!this.game.db.prepare('SELECT 1 FROM players WHERE id = ?').get(player)) return null; // erased meanwhile; the admin sees it in the PayMongo account
      this.add(player, receipt.pesos, 'topup');
      return { player, got: receipt.pesos };
    });
  }

  /** The player says they paid. Works even when the message of the payment company never arrives. */
  async check(playerId: number) {
    const waiting = this.game.db
      .prepare('SELECT session FROM topups WHERE player_id = ? AND payment IS NULL AND session IS NOT NULL AND opened_at > ? ORDER BY id DESC LIMIT 3')
      .all(playerId, this.game.now() - LOOK_BACK_MS);
    let got = 0;
    let failed = false;
    for (const { session } of waiting)
      try {
        got += (await this.settle(String(session)))?.got ?? 0;
      } catch (e) {
        console.error('Top-up could not be checked:', e instanceof Error ? e.message : e);
        failed = true;
      }
    if (failed && !got) throw new GameError(424, 'payment_unavailable');
    return { got, ...this.view(playerId) };
  }

  /** A message from the payment company. */
  async hear(body: string, signature: string) {
    if (!this.payments) throw new GameError(404, 'not_found');
    let session: string | null;
    try {
      session = this.payments.message(body, signature, this.game.now());
    } catch {
      throw new GameError(401, 'unauthorized');
    }
    return session === null ? null : this.settle(session);
  }
}
