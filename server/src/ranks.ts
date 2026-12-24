import { randomUUID } from 'node:crypto';
import type { Friends } from './friends.ts';
import { catalog, type Game, GameError, type Params } from './game.ts';

const DAY = 86_400_000;
const SHOWN = 20;
const WINNERS = 3;
/** Farming counts the worth of what a player grew, caught and made. Pretty counts hearts from visitors, show the votes for an animal. */
const BOARDS = ['farming', 'pretty', 'show'] as const;
type Board = (typeof BOARDS)[number];

export const RANK_SCHEMA = `
CREATE TABLE IF NOT EXISTS rank_points (
  week INTEGER NOT NULL,
  player_id INTEGER NOT NULL REFERENCES players(id),
  points INTEGER NOT NULL,
  at INTEGER NOT NULL, -- of the last change: on a tie, whoever got there first is ahead
  PRIMARY KEY (week, player_id)
) STRICT;
CREATE TABLE IF NOT EXISTS hearts (
  week INTEGER NOT NULL,
  owner INTEGER NOT NULL REFERENCES players(id),
  giver INTEGER NOT NULL REFERENCES players(id),
  at INTEGER NOT NULL,
  PRIMARY KEY (week, owner, giver)
) STRICT;
CREATE INDEX IF NOT EXISTS hearts_by_giver ON hearts (giver, at);
CREATE TABLE IF NOT EXISTS trophies (
  player_id INTEGER NOT NULL REFERENCES players(id),
  week INTEGER NOT NULL,
  board TEXT NOT NULL, -- 'farming', 'pretty' or 'show'
  place INTEGER NOT NULL,
  seen INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (player_id, week, board)
) STRICT;`;

const SCORES: Record<Board, string> = {
  farming: 'SELECT player_id, points, at FROM rank_points WHERE week = ?1',
  pretty: 'SELECT owner AS player_id, count(*) AS points, max(at) AS at FROM hearts WHERE week = ?1 GROUP BY owner',
  show: 'SELECT owner AS player_id, count(*) AS points, max(at) AS at FROM show_votes WHERE week = ?1 GROUP BY owner',
};
const placed = (board: Board, among = '') =>
  `SELECT p.id, p.name, p.visits_open, s.points, row_number() OVER (ORDER BY s.points DESC, s.at, p.id) AS place
   FROM (${SCORES[board]}) s JOIN players p ON p.id = s.player_id WHERE p.suspended_reason IS NULL AND s.points > 0 ${among}`;

/** Weekly rankings. They start again every Monday, and the three best of each board get a trophy. */
export class Ranks {
  private game: Game;
  private settled = -1;
  private visiting = new Map<number, number>(); // visitor -> whose farm they saw last
  /** What clients get instead of player ids. New after every restart. */
  private keys = new Map<string, number>();
  private keyOf = new Map<number, string>();

  constructor(game: Game) {
    this.game = game;
  }

  private weekOf(dayStart: number) {
    // Day 0 was a Thursday, so three days earlier was a Monday.
    return Math.floor((Math.round(dayStart / DAY + catalog.quests.dayOffsetHours / 24) + 3) / 7);
  }

  week() {
    return this.weekOf(this.game.dayStart());
  }

  /** When the next week starts. */
  endsAt() {
    return ((this.week() + 1) * 7 - 3) * DAY - catalog.quests.dayOffsetHours * 3_600_000;
  }

  /** Call inside a transaction. Adds the worth of new goods. */
  earn(playerId: number, items: Record<string, number>) {
    const worth = Object.entries(items).reduce((sum, [item, qty]) => sum + (catalog.items[item]?.sellPrice ?? 0) * qty, 0);
    if (worth <= 0) return;
    this.game.db
      .prepare('INSERT INTO rank_points (week, player_id, points, at) VALUES (?, ?, ?, ?) ON CONFLICT DO UPDATE SET points = points + excluded.points, at = excluded.at')
      .run(this.week(), playerId, worth, this.game.now());
  }

  /** Hands out the trophies of weeks that are over. Cheap to call often. */
  settle() {
    const now = this.week();
    if (this.settled === now) return;
    const { db } = this.game;
    this.game.transaction(() => {
      for (const { week } of db.prepare('SELECT week FROM rank_points WHERE week < ?1 UNION SELECT week FROM hearts WHERE week < ?1 UNION SELECT week FROM show_votes WHERE week < ?1').all(now))
        for (const board of BOARDS)
          for (const { id, place } of db.prepare(`SELECT * FROM (${placed(board)}) WHERE place <= ${WINNERS}`).all(Number(week))) {
            db.prepare('INSERT OR IGNORE INTO trophies (player_id, week, board, place) VALUES (?, ?, ?, ?)').run(Number(id), Number(week), board, Number(place));
            const coins = board === 'show' ? catalog.show.prizes[Number(place) - 1]! : 0;
            db.prepare('UPDATE players SET rev = rev + 1, coins = coins + ? WHERE id = ?').run(coins, Number(id));
          }
      db.prepare('DELETE FROM rank_points WHERE week < ?').run(now);
      db.prepare('DELETE FROM hearts WHERE week < ?').run(now);
      this.game.show.tidy(now);
    });
    this.settled = now;
  }

  /** Best ones first. */
  trophies(playerId: number) {
    return this.game.db
      .prepare('SELECT board, place, seen FROM trophies WHERE player_id = ? ORDER BY place, week DESC, board LIMIT 100')
      .all(playerId)
      .map((r) => ({ board: String(r.board), place: Number(r.place), isNew: r.seen === 0 }));
  }

  seen(playerId: number) {
    this.game.db.prepare('UPDATE trophies SET seen = 1 WHERE player_id = ?').run(playerId);
    return {};
  }

  view(playerId: number, friends: Friends, query: URLSearchParams) {
    const board = BOARDS.find((b) => b === query.get('board')) ?? 'farming';
    const mine = new Set(friends.of(playerId).map((f) => f.player));
    const onlyFriends = query.get('who') === 'friends';
    const among = onlyFriends ? 'AND p.id IN (SELECT value FROM json_each(?2))' : '';
    const args = onlyFriends ? [JSON.stringify([playerId, ...mine])] : [];
    const hidden = this.hiddenFrom(playerId);
    const rows = this.game.db.prepare(`SELECT * FROM (${placed(board, among)}) WHERE place <= ${SHOWN} OR id = ${Number(playerId)} ORDER BY place`).all(this.week(), ...args);
    const shown = rows.map((r) => {
      const id = Number(r.id);
      const open = r.visits_open === 1 || (r.visits_open === 2 && mine.has(id));
      return { place: Number(r.place), name: String(r.name), points: Number(r.points), me: id === playerId, key: id !== playerId && open ? this.key(id) : null, id };
    });
    return {
      board,
      who: onlyFriends ? 'friends' : 'everyone',
      endsAt: this.endsAt(),
      rows: shown.filter((r) => !hidden.has(r.id)).map(({ id: _, ...row }) => row),
    };
  }

  /** Who this player hides, or is hidden by. */
  hiddenFrom(playerId: number) {
    const rows = this.game.db.prepare('SELECT player_id AS a, hidden_id AS b FROM hidden_players WHERE player_id = ?1 OR hidden_id = ?1').all(playerId);
    return new Set(rows.map((r) => Number(r.a === playerId ? r.b : r.a)));
  }

  playerOf(key: unknown) {
    return typeof key === 'string' ? this.keys.get(key) : undefined;
  }

  key(playerId: number) {
    let key = this.keyOf.get(playerId);
    if (!key) {
      key = randomUUID();
      this.keyOf.set(playerId, key);
      this.keys.set(key, playerId);
    }
    return key;
  }

  /** The farm behind a row of a board, or null when it is closed. */
  visitRow(playerId: number, friends: Friends, body: Params) {
    const owner = this.playerOf(body.key);
    const gone = owner === undefined || this.hiddenFrom(playerId).has(owner) || !this.game.db.prepare('SELECT 1 FROM players WHERE id = ? AND suspended_reason IS NULL').get(owner);
    return { farm: gone ? null : this.visit(playerId, owner, friends.areFriends(playerId, owner)) };
  }

  /** What a visitor sees, or null. The next heart goes to this farm. */
  visit(visitor: number, owner: number, toFriend: boolean) {
    const farm = this.game.publicFarm(owner, toFriend);
    if (!farm) return null;
    this.visiting.set(visitor, owner);
    return { ...farm, mayHelp: this.game.helpers.may(owner, visitor), hearted: Boolean(this.game.db.prepare('SELECT 1 FROM hearts WHERE week = ? AND owner = ? AND giver = ?').get(this.week(), owner, visitor)) };
  }

  /** Whose farm this player saw last. */
  visitedBy(visitor: number) {
    return this.visiting.get(visitor);
  }

  /** One for each farm a week, a few a day, and only from players past the first lessons, so extra accounts are little use. */
  giveHeart(giver: number) {
    const { db } = this.game;
    const owner = this.visiting.get(giver);
    if (owner === undefined || owner === giver || !db.prepare('SELECT 1 FROM players WHERE id = ?').get(owner)) throw new GameError(409, 'visit_again');
    if (!this.game.guideDone(giver)) throw new GameError(409, 'finish_guide_first');
    if (db.prepare('SELECT 1 FROM hearts WHERE week = ? AND owner = ? AND giver = ?').get(this.week(), owner, giver)) throw new GameError(409, 'heart_given');
    const { n } = db.prepare('SELECT count(*) AS n FROM hearts WHERE giver = ? AND at >= ?').get(giver, this.game.dayStart())!;
    if (Number(n) >= catalog.heartsPerDay) throw new GameError(409, 'no_hearts_left');
    db.prepare('INSERT INTO hearts (week, owner, giver, at) VALUES (?, ?, ?, ?)').run(this.week(), owner, giver, this.game.now());
    return {};
  }

  forget(playerId: number) {
    const { db } = this.game;
    db.prepare('DELETE FROM rank_points WHERE player_id = ?').run(playerId);
    db.prepare('DELETE FROM trophies WHERE player_id = ?').run(playerId);
    db.prepare('DELETE FROM hearts WHERE owner = ? OR giver = ?').run(playerId, playerId);
    this.visiting.delete(playerId);
    this.keys.delete(this.keyOf.get(playerId) ?? '');
    this.keyOf.delete(playerId);
  }
}
