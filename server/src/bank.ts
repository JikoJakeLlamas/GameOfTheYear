import { catalog, type Game, GameError, type Params } from './game.ts';

export type BankCatalog = {
  percent: number; // a day, rounded down
  mostPerDay: number; // so that saving never beats farming
  mostDays: number; // interest waits this long for a player who is away
};

/** `steady` is the lowest amount since the last midnight: only coins that stay a whole day earn interest. */
export const BANK_SCHEMA = `
CREATE TABLE IF NOT EXISTS savings (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  saved INTEGER NOT NULL CHECK (saved >= 0),
  steady INTEGER NOT NULL,
  earned INTEGER NOT NULL, -- all interest so far
  day INTEGER NOT NULL
) STRICT;`;

const DAY = 86_400_000;

/** Keeps coins and pays a little interest every midnight. Game coins only. */
export class Bank {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.save_coins = (id, p) => this.move(id, p, 1);
    game.moreActions.take_coins = (id, p) => this.move(id, p, -1);
  }

  private interest(amount: number) {
    return Math.min(catalog.bank.mostPerDay, Math.floor((amount * catalog.bank.percent) / 100));
  }

  /** The account as of now, with the interest of the midnights since it was last written. */
  private account(playerId: number) {
    const today = Math.floor(this.game.dayStart() / DAY);
    const row = this.game.db.prepare('SELECT saved, steady, earned, day FROM savings WHERE player_id = ?').get(playerId);
    if (!row) return { saved: 0, steady: 0, earned: 0, today };
    let [saved, steady, earned] = [Number(row.saved), Number(row.steady), Number(row.earned)];
    const nights = today - Number(row.day);
    for (let i = 0; i < Math.min(nights, catalog.bank.mostDays); i++) {
      const more = this.interest(steady);
      saved += more;
      earned += more;
      steady = saved;
    }
    return { saved, steady, earned, today };
  }

  saved(playerId: number) {
    return this.account(playerId).saved;
  }

  view(playerId: number) {
    const { saved, steady, earned } = this.account(playerId);
    return { saved, earned, next: this.interest(steady), nextAt: this.game.dayStart() + DAY };
  }

  private move(playerId: number, p: Params, way: 1 | -1) {
    const { amount } = p;
    if (!Number.isSafeInteger(amount) || (amount as number) < 1) throw new GameError(400, 'bad_amount');
    const coins = (amount as number) * way;
    const { saved, steady, earned, today } = this.account(playerId);
    if (saved + coins < 0) throw new GameError(409, 'not_enough_saved');
    if (way > 0) this.game.pay(playerId, coins);
    else this.game.db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(-coins, playerId);
    this.game.db
      .prepare('INSERT OR REPLACE INTO savings (player_id, saved, steady, earned, day) VALUES (?, ?, ?, ?, ?)')
      .run(playerId, saved + coins, Math.min(steady, saved + coins), earned, today);
    return { coins: -coins };
  }
}
