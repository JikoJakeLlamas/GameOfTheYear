import { catalog, type Game, GameError, hash, type Params } from './game.ts';
import type { Finished, Quest } from './quests.ts';

export type Festival = {
  id: string;
  name: string;
  hello: string; // what townsfolk say
  icon: string;
  from: string; // "MM-DD" in the time zone of the quests, both days included
  to: string;
  tasks: Omit<Quest, 'reward'>[];
  prizes: Record<string, number | undefined>; // decoration -> stars
};
export type FestivalCatalog = { giftStars: number; giftCoins: number; taskStars: number; tasksPerDay: number; list: Festival[] };

const DAY = 86_400_000;
const GIFT = 'gift'; // kept with the tasks of the day

export const FESTIVAL_SCHEMA = `
CREATE TABLE IF NOT EXISTS festival_days (
  player_id INTEGER NOT NULL REFERENCES players(id),
  day INTEGER NOT NULL,
  task TEXT NOT NULL,
  amount INTEGER NOT NULL,
  done INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (player_id, day, task)
) STRICT;
CREATE TABLE IF NOT EXISTS festival_stars (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  stars INTEGER NOT NULL
) STRICT;`;

/** Special days in town: one gift and a few tasks a day give stars, and stars buy decorations that nothing else gives. */
export class Festivals {
  /** For tests: the id of a festival that never ends, or null for none. */
  fixed: string | null | undefined;
  private game: Game;
  private today: () => number;
  private dayStart: (day: number) => number;
  private known: { day: number; until: number; next: { id: string; startsAt: number } | null } | undefined;

  constructor(game: Game, days: { today(): number; dayStart(day: number): number }) {
    this.game = game;
    this.today = () => days.today();
    this.dayStart = (day) => days.dayStart(day);
    game.moreActions.festival_gift = (id) => this.openGift(id);
    game.moreActions.swap_stars = (id, p) => this.swap(id, p.prize);
  }

  /** The festival on a day, if any. */
  on(day: number): Festival | undefined {
    if (this.fixed !== undefined) return catalog.festivals.list.find((f) => f.id === this.fixed);
    const date = new Date(day * DAY).toISOString().slice(5, 10);
    // One that starts in December may end in January.
    return catalog.festivals.list.find(({ from, to }) => (from <= to ? date >= from && date <= to : date >= from || date <= to));
  }

  /** The same for everyone, and other ones tomorrow. */
  private tasks(festival: Festival, day: number) {
    const order = (id: string) => hash(`${day}:${festival.id}:${id}`);
    return [...festival.tasks].sort((a, b) => (order(a.id) < order(b.id) ? -1 : 1)).slice(0, catalog.festivals.tasksPerDay);
  }

  private rows(playerId: number, day: number) {
    const rows = this.game.db.prepare('SELECT task, amount, done FROM festival_days WHERE player_id = ? AND day = ?').all(playerId, day);
    return new Map(rows.map((r) => [String(r.task), { amount: Number(r.amount), done: r.done === 1 }]));
  }

  private save(playerId: number, day: number, task: string, amount: number, done: boolean) {
    this.game.db.prepare('DELETE FROM festival_days WHERE player_id = ? AND day < ?').run(playerId, day);
    this.game.db.prepare('INSERT OR REPLACE INTO festival_days (player_id, day, task, amount, done) VALUES (?, ?, ?, ?, ?)').run(playerId, day, task, amount, done ? 1 : 0);
  }

  private stars(playerId: number) {
    return Number(this.game.db.prepare('SELECT stars FROM festival_stars WHERE player_id = ?').get(playerId)?.stars ?? 0);
  }

  private addStars(playerId: number, stars: number) {
    this.game.db.prepare('INSERT INTO festival_stars (player_id, stars) VALUES (?, ?) ON CONFLICT DO UPDATE SET stars = stars + excluded.stars').run(playerId, stars);
  }

  /** When today's festival ends and which one comes after it. Looked up once a day. */
  private ahead(day: number) {
    if (this.known?.day === day && this.fixed === undefined) return this.known;
    const now = this.on(day);
    let until = day + 1;
    while (now && until < day + 60 && this.on(until) === now) until++;
    let start = until;
    while (start < day + 366 && !this.on(start)) start++;
    const next = this.on(start);
    return (this.known = { day, until: this.dayStart(until), next: next ? { id: next.id, startsAt: this.dayStart(start) } : null });
  }

  view(playerId: number) {
    const day = this.today();
    const festival = this.on(day);
    const { until, next } = this.ahead(day);
    const rows = this.rows(playerId, day);
    return {
      stars: this.stars(playerId),
      now: festival
        ? {
            id: festival.id,
            endsAt: until,
            giftOpened: rows.has(GIFT),
            tasks: this.tasks(festival, day).map(({ id }) => ({ id, amount: rows.get(id)?.amount ?? 0, done: rows.get(id)?.done ?? false })),
          }
        : null,
      next,
    };
  }

  /** Call inside a transaction, like Quests.record. */
  record(playerId: number, event: string, of: string | undefined, qty: number): { finished: Finished[]; changed: boolean } {
    const day = this.today();
    const festival = this.on(day);
    const finished: Finished[] = [];
    let changed = false;
    if (!festival) return { finished, changed };
    const rows = this.rows(playerId, day);
    const { taskStars } = catalog.festivals;
    for (const task of this.tasks(festival, day)) {
      if (rows.get(task.id)?.done || task.event !== event || (task.of && task.of !== of)) continue;
      const amount = Math.min(task.qty, (rows.get(task.id)?.amount ?? 0) + qty);
      const done = amount >= task.qty;
      this.save(playerId, day, task.id, amount, done);
      changed = true;
      if (!done) continue;
      this.addStars(playerId, taskStars);
      finished.push({ text: task.text, reward: { stars: taskStars } });
    }
    return { finished, changed };
  }

  private openGift(playerId: number) {
    const day = this.today();
    if (!this.on(day)) throw new GameError(409, 'no_festival');
    if (this.rows(playerId, day).has(GIFT)) throw new GameError(409, 'gift_opened');
    const { giftStars: stars, giftCoins: coins } = catalog.festivals;
    this.save(playerId, day, GIFT, 1, true);
    this.addStars(playerId, stars);
    this.game.db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(coins, playerId);
    return { stars, coins };
  }

  private swap(playerId: number, prize: Params[string]) {
    const festival = this.on(this.today());
    if (!festival) throw new GameError(409, 'no_festival');
    if (typeof prize !== 'string' || !Object.hasOwn(festival.prizes, prize)) throw new GameError(400, 'unknown_prize');
    const stars = festival.prizes[prize]!;
    if (this.stars(playerId) < stars) throw new GameError(409, 'not_enough_stars');
    this.addStars(playerId, -stars);
    this.game.addItem(playerId, prize, 1);
    return { prize, stars };
  }
}
