import { catalog, type Game, GameError, type Params } from './game.ts';

export type BarangayCatalog = {
  /** Each bed grows one crop. It moves on to the next crop every week. */
  beds: { x: number; y: number; w: number; h: number }[];
  crops: string[];
  /** Vegetables that everyone brings in together from Monday to Sunday, and what each helper gets for it. */
  goals: { vegetables: number; coins: number; items: Record<string, number | undefined> }[];
  minJobs: number; // so much work in the week earns the rewards
  perDay: number; // jobs one player can do in a day
  paid: number; // the first few of those give a coin each
};
type Row = Record<string, unknown>;
export type Plot = { x: number; y: number; crop: string; plantedAt: number; readyAt: number; watered: boolean };
/** One changed tile, for everyone who is there. */
export type FieldNews = { x: number; y: number; plot: Plot | null; total: number };

const SHOWN = 10;

export const BARANGAY_SCHEMA = `
CREATE TABLE IF NOT EXISTS barangay_plots ( -- one field for everyone
  x INTEGER NOT NULL,
  y INTEGER NOT NULL,
  crop TEXT NOT NULL,
  planted_at INTEGER NOT NULL,
  ready_at INTEGER NOT NULL,
  watered INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (x, y)
) STRICT;
CREATE TABLE IF NOT EXISTS barangay_weeks (week INTEGER PRIMARY KEY, vegetables INTEGER NOT NULL) STRICT;
CREATE TABLE IF NOT EXISTS barangay_work (
  week INTEGER NOT NULL,
  player_id INTEGER NOT NULL REFERENCES players(id),
  jobs INTEGER NOT NULL,
  day INTEGER NOT NULL, -- of the last job
  today INTEGER NOT NULL, -- jobs on that day
  claimed INTEGER NOT NULL DEFAULT 0, -- rewards taken so far
  PRIMARY KEY (week, player_id)
) STRICT;`;

/** The barangay farm: one field that all players plant, water and harvest together for a weekly goal. */
export class Barangay {
  /** Set by the server, to tell the players who are there. */
  onNews: (news: FieldNews) => void = () => {};
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.tend = (id, p) => this.tend(id, p);
    game.moreActions.barangay_reward = (id) => this.reward(id);
    // The vegetables stay in the total: they were for everyone.
    game.beforeDelete.push((id) => game.db.prepare('DELETE FROM barangay_work WHERE player_id = ?').run(id));
  }

  private total(week: number) {
    return Number(this.game.db.prepare('SELECT vegetables FROM barangay_weeks WHERE week = ?').get(week)?.vegetables ?? 0);
  }

  private reached(vegetables: number) {
    return catalog.barangay.goals.filter((g) => vegetables >= g.vegetables).length;
  }

  private work(playerId: number, week: number) {
    const row = this.game.db.prepare('SELECT jobs, day, today, claimed FROM barangay_work WHERE week = ? AND player_id = ?').get(week, playerId);
    return { jobs: Number(row?.jobs ?? 0), today: row?.day === this.game.dayStart() ? Number(row.today) : 0, claimed: Number(row?.claimed ?? 0) };
  }

  /** Rewards that were earned and not taken yet. Those of earlier weeks stay until they are taken. */
  private due(playerId: number) {
    return this.game.db
      .prepare('SELECT w.week, w.claimed, t.vegetables FROM barangay_work w JOIN barangay_weeks t ON t.week = w.week WHERE w.player_id = ? AND w.jobs >= ? ORDER BY w.week')
      .all(playerId, catalog.barangay.minJobs)
      .map((r) => ({ week: Number(r.week), claimed: Number(r.claimed), reached: this.reached(Number(r.vegetables)) }))
      .filter((r) => r.reached > r.claimed);
  }

  waiting(playerId: number) {
    return this.due(playerId).reduce((sum, { claimed, reached }) => sum + reached - claimed, 0);
  }

  /** The player's own part, for the state of the game. */
  view(playerId: number) {
    const { jobs, today, claimed } = this.work(playerId, this.game.ranks.week());
    return { jobs, today, claimed, waiting: this.waiting(playerId) };
  }

  /** What each bed grows this week. */
  private cropAt(x: unknown, y: unknown): string {
    if (!Number.isInteger(x) || !Number.isInteger(y)) throw new GameError(400, 'bad_tile');
    const { beds } = catalog.barangay;
    const bed = beds.findIndex((b) => Number(x) >= b.x && Number(x) < b.x + b.w && Number(y) >= b.y && Number(y) < b.y + b.h);
    if (bed < 0) throw new GameError(400, 'bad_tile');
    return this.cropOf(bed);
  }

  private cropOf(bed: number) {
    const { crops } = catalog.barangay;
    return crops[(bed + this.game.ranks.week()) % crops.length]!;
  }

  private plot(r: Row): Plot {
    return { x: Number(r.x), y: Number(r.y), crop: String(r.crop), plantedAt: Number(r.planted_at), readyAt: Number(r.ready_at), watered: r.watered === 1 };
  }

  /** The whole field, the goal and who worked the most. */
  field(playerId: number) {
    const { db, ranks } = this.game;
    const week = ranks.week();
    const workers = db
      .prepare(
        `SELECT p.id, p.name, w.jobs FROM barangay_work w JOIN players p ON p.id = w.player_id
         WHERE w.week = ?1 AND p.suspended_reason IS NULL
           AND NOT EXISTS (SELECT 1 FROM hidden_players WHERE (player_id = ?2 AND hidden_id = p.id) OR (player_id = p.id AND hidden_id = ?2))
         ORDER BY w.jobs DESC, p.id LIMIT ${SHOWN}`,
      )
      .all(week, playerId)
      .map((r) => ({ name: String(r.name), jobs: Number(r.jobs), me: Number(r.id) === playerId }));
    return {
      plots: db.prepare('SELECT * FROM barangay_plots ORDER BY y, x').all().map((r) => this.plot(r)),
      crops: catalog.barangay.beds.map((_, i) => this.cropOf(i)),
      total: this.total(week),
      endsAt: ranks.endsAt(),
      workers,
      helpers: Number(db.prepare('SELECT count(*) AS n FROM barangay_work WHERE week = ?').get(week)!.n),
    };
  }

  /** One job on one tile. `what` is what the player saw, so whoever comes second never does something else by accident. */
  private tend(playerId: number, { what, x, y }: Params) {
    const { db, ranks } = this.game;
    const { perDay, paid, minJobs } = catalog.barangay;
    const crop = this.cropAt(x, y);
    const at = [x as number, y as number] as const;
    const week = ranks.week();
    const mine = this.work(playerId, week);
    if (mine.today >= perDay) throw new GameError(409, 'worked_enough');
    const row = db.prepare('SELECT * FROM barangay_plots WHERE x = ? AND y = ?').get(...at);
    const now = this.game.now();
    const before = this.total(week);
    let brought = 0;
    let more: object = {};
    if (what === 'plant') {
      if (row) throw new GameError(409, 'already_planted');
      db.prepare('INSERT INTO barangay_plots (x, y, crop, planted_at, ready_at) VALUES (?, ?, ?, ?, ?)').run(...at, crop, now, this.game.weather.ripeAt(now, catalog.crops[crop]!.growSeconds));
      more = { crop };
    } else if (what === 'water') {
      if (!row) throw new GameError(409, 'nothing_planted');
      if (row.watered) throw new GameError(409, 'already_watered');
      const wait = Number(row.ready_at) - now;
      if (wait <= 0) throw new GameError(409, 'already_ripe');
      const savedMs = Math.floor(wait * catalog.help.waterSaves);
      db.prepare('UPDATE barangay_plots SET ready_at = ready_at - ?, watered = 1 WHERE x = ? AND y = ?').run(savedMs, ...at);
      more = { savedMs };
    } else if (what === 'harvest') {
      if (!row) throw new GameError(409, 'nothing_planted');
      if (Number(row.ready_at) > now) throw new GameError(409, 'not_ready');
      const { produce, yield: amount } = catalog.crops[String(row.crop)]!;
      db.prepare('DELETE FROM barangay_plots WHERE x = ? AND y = ?').run(...at);
      db.prepare('INSERT INTO barangay_weeks (week, vegetables) VALUES (?, ?) ON CONFLICT DO UPDATE SET vegetables = vegetables + excluded.vegetables').run(week, amount);
      brought = amount;
      more = { produce, amount }; // not called item and qty: it is not the player's own harvest
    } else throw new GameError(400, 'bad_request');
    db.prepare(
      `INSERT INTO barangay_work (week, player_id, jobs, day, today) VALUES (?1, ?2, 1, ?3, 1)
       ON CONFLICT DO UPDATE SET jobs = jobs + 1, day = ?3, today = ?4`,
    ).run(week, playerId, this.game.dayStart(), mine.today + 1);
    const coins = mine.today < paid ? 1 : 0;
    if (coins) db.prepare('UPDATE players SET coins = coins + 1 WHERE id = ?').run(playerId);
    const total = before + brought;
    const goal = this.reached(total) > this.reached(before) ? this.reached(total) : 0;
    // The games of the others notice their reward at the next check-in.
    if (goal) db.prepare('UPDATE players SET rev = rev + 1 WHERE id IN (SELECT player_id FROM barangay_work WHERE week = ? AND jobs >= ?)').run(week, minJobs);
    const after = db.prepare('SELECT * FROM barangay_plots WHERE x = ? AND y = ?').get(...at);
    const plot = after ? this.plot(after) : null;
    this.onNews({ x: at[0], y: at[1], plot, total });
    return { what, x, y, plot, total, goal, coins, ...more };
  }

  /** Everything that waits, from all weeks at once. */
  private reward(playerId: number) {
    const due = this.due(playerId);
    if (!due.length) throw new GameError(409, 'no_reward');
    let coins = 0;
    const got: Record<string, number> = {};
    for (const { week, claimed, reached } of due) {
      for (const goal of catalog.barangay.goals.slice(claimed, reached)) {
        coins += goal.coins;
        for (const [item, qty] of Object.entries(goal.items)) got[item] = (got[item] ?? 0) + qty!;
      }
      this.game.db.prepare('UPDATE barangay_work SET claimed = ? WHERE week = ? AND player_id = ?').run(reached, week, playerId);
    }
    this.game.db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(coins, playerId);
    for (const [item, qty] of Object.entries(got)) this.game.addItem(playerId, item, qty);
    return { coins, got };
  }
}
