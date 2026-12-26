import type { DatabaseSync } from 'node:sqlite';
import { catalog, hash } from './game.ts';

export type Quest = {
  id: string;
  text: string;
  tip?: string;
  /** An action name, 'visit' or 'greet' in town, 'meet' for the list of friends, or 'own' for animals the player has. */
  event: string;
  of?: string; // only this item, crop or animal counts
  qty: number;
  reward: { coins?: number; stars?: number; items?: Record<string, number | undefined> };
  needs?: string; // offered only to players who have this animal, a 'tree' or a 'friend'
};
export type QuestCatalog = {
  guide: Quest[]; // done in order
  daily: Quest[];
  dailyCount: number;
  dailyAfter: string; // guide quest that opens the daily ones
  graduateAfter: string; // guide quest after which players may trade and vote. What follows it is extra.
  dayOffsetHours: number; // days change at midnight in this time zone
};
export type Finished = { text: string; reward: Quest['reward']; title?: string }; // title: for the album

const DAY = 86_400_000;
const GUIDE = 0; // the `day` of guide quests

export const QUEST_SCHEMA = `
CREATE TABLE IF NOT EXISTS quest_progress (
  player_id INTEGER NOT NULL REFERENCES players(id),
  day INTEGER NOT NULL, -- 0 for guide quests
  quest TEXT NOT NULL,
  amount INTEGER NOT NULL,
  done INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (player_id, day, quest)
) STRICT;`;

/** Counts what players do towards quests. Rewards are paid at once, so nobody can forget to collect one. */
export class Quests {
  private db: DatabaseSync;
  private now: () => number;
  private pay: (playerId: number, reward: Quest['reward']) => void;

  constructor(db: DatabaseSync, now: () => number, pay: (playerId: number, reward: Quest['reward']) => void) {
    this.db = db;
    this.now = now;
    this.pay = pay;
  }

  today() {
    return Math.floor((this.now() + catalog.quests.dayOffsetHours * 3_600_000) / DAY);
  }

  dayStart(day: number) {
    return day * DAY - catalog.quests.dayOffsetHours * 3_600_000;
  }

  /** One of the first steps that this player does not need any more. */
  skip(playerId: number, id: string) {
    this.db.prepare('INSERT OR IGNORE INTO quest_progress (player_id, day, quest, amount, done) VALUES (?, ?, ?, ?, 1)').run(playerId, GUIDE, id, catalog.quests.guide.find((q) => q.id === id)!.qty);
  }

  /** Whether this player is past the lessons for newcomers. */
  guideDone(playerId: number) {
    return this.rows(playerId, GUIDE).get(catalog.quests.graduateAfter)?.done ?? false;
  }

  private rows(playerId: number, day: number) {
    const rows = this.db.prepare('SELECT quest, amount, done FROM quest_progress WHERE player_id = ? AND day = ?').all(playerId, day);
    return new Map(rows.map((r) => [String(r.quest), { amount: Number(r.amount), done: r.done === 1 }]));
  }

  private amount(playerId: number, quest: Quest, saved: number) {
    if (quest.event !== 'own') return saved;
    const { n } = this.db.prepare('SELECT count(*) AS n FROM animals WHERE player_id = ? AND kind = ?').get(playerId, quest.of!)!;
    return Math.min(quest.qty, Number(n));
  }

  /** The same three all day: only animals, trees and friends the player already had when the day began matter. */
  private dailies(playerId: number, day: number): Quest[] {
    const { daily, dailyCount } = catalog.quests;
    const had = new Set(
      this.db.prepare('SELECT DISTINCT kind FROM animals WHERE player_id = ? AND born_at < ?').all(playerId, this.dayStart(day)).map((r) => String(r.kind)),
    );
    if (this.db.prepare('SELECT 1 FROM trees WHERE player_id = ? AND planted_at < ?').get(playerId, this.dayStart(day))) had.add('tree');
    if (this.db.prepare("SELECT 1 FROM friends WHERE (asker = ?1 OR answerer = ?1) AND status = 'friends' AND at < ?2").get(playerId, this.dayStart(day))) had.add('friend');
    const order = (q: Quest) => hash(`${day}:${playerId}:${q.id}`);
    return daily
      .filter((q) => !q.needs || had.has(q.needs))
      .sort((a, b) => (order(a) < order(b) ? -1 : 1))
      .slice(0, dailyCount);
  }

  /** Call inside a transaction. Returns what was finished, and whether anything changed. */
  record(playerId: number, event: string, of: string | undefined, qty: number): { finished: Finished[]; changed: boolean } {
    const { guide, dailyAfter } = catalog.quests;
    const day = this.today();
    const finished: Finished[] = [];
    let changed = false;
    const save = this.db.prepare(
      `INSERT INTO quest_progress (player_id, day, quest, amount, done) VALUES (?, ?, ?, ?, ?)
       ON CONFLICT DO UPDATE SET amount = excluded.amount, done = excluded.done`,
    );
    const count = (quest: Quest, on: number, saved: { amount: number; done: boolean } | undefined) => {
      const before = saved?.amount ?? 0;
      if (saved?.done || quest.event !== event || (quest.of && quest.of !== of) || before >= quest.qty) return before;
      const after = Math.min(quest.qty, before + qty);
      save.run(playerId, on, quest.id, after, 0);
      changed = true;
      return after;
    };
    const finish = (quest: Quest, on: number) => {
      save.run(playerId, on, quest.id, quest.qty, 1);
      this.pay(playerId, quest.reward);
      finished.push({ text: quest.text, reward: quest.reward });
      changed = true;
    };

    const guideRows = this.rows(playerId, GUIDE);
    // Later guide quests count too, so doing things early is never wasted.
    const amounts = guide.map((q) => count(q, GUIDE, guideRows.get(q.id)));
    for (const [i, quest] of guide.entries()) {
      if (guideRows.get(quest.id)?.done) continue;
      if (this.amount(playerId, quest, amounts[i]!) < quest.qty) break;
      finish(quest, GUIDE);
    }
    if (guideRows.get(dailyAfter)?.done) {
      const rows = this.rows(playerId, day);
      this.db.prepare('DELETE FROM quest_progress WHERE player_id = ? AND day > 0 AND day < ?').run(playerId, day);
      for (const quest of this.dailies(playerId, day))
        if (!rows.get(quest.id)?.done && count(quest, day, rows.get(quest.id)) >= quest.qty) finish(quest, day);
    }
    return { finished, changed };
  }

  state(playerId: number) {
    const { guide, dailyAfter } = catalog.quests;
    const day = this.today();
    const guideRows = this.rows(playerId, GUIDE);
    const step = guide.findIndex((q) => !guideRows.get(q.id)?.done);
    const current = guide[step];
    const rows = this.rows(playerId, day);
    return {
      guide: current ? { id: current.id, step, amount: this.amount(playerId, current, guideRows.get(current.id)?.amount ?? 0) } : null,
      daily: guideRows.get(dailyAfter)?.done
        ? this.dailies(playerId, day).map((q) => ({ id: q.id, amount: rows.get(q.id)?.amount ?? 0, done: rows.get(q.id)?.done ?? false }))
        : null,
      nextDayAt: this.dayStart(day + 1),
    };
  }
}
