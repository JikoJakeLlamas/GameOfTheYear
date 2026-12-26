import { randomInt } from 'node:crypto';
import { type Game, GameError, type Params } from './game.ts';
import { Limiter } from './limiter.ts';

export const MAX_FRIENDS = 50; // also the most requests that can wait for an answer
const ONLINE_MS = 150_000; // the game checks in every 60 seconds while open
const QUIET_AFTER_NO_MS = 7 * 86_400_000;
const LETTERS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // no letters that look like numbers

type Row = { id: number; asker: number; answerer: number; status: string; at: number };

/**
 * Friendship needs a yes from both sides. A pair has at most one row, whose id is all the client ever sees.
 * The asker is never told about a no or a block, so saying no is always safe.
 */
export class Friends {
  private game: Game;
  private asks: Limiter;

  constructor(game: Game) {
    this.game = game;
    this.asks = new Limiter(20, 3_600_000, game.now);
    game.db.exec(`
CREATE TABLE IF NOT EXISTS friend_codes (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  code TEXT NOT NULL UNIQUE
) STRICT;`);
    game.beforeDelete.push((id) => {
      game.db.prepare('DELETE FROM friends WHERE asker = ? OR answerer = ?').run(id, id);
      game.db.prepare('DELETE FROM friend_codes WHERE player_id = ?').run(id);
    });
  }

  private pair(a: number, b: number) {
    return this.game.db
      .prepare('SELECT * FROM friends WHERE min(asker, answerer) = ? AND max(asker, answerer) = ?')
      .get(Math.min(a, b), Math.max(a, b)) as Row | undefined;
  }

  areFriends(a: number, b: number) {
    return this.pair(a, b)?.status === 'friends';
  }

  /** The friendship of these two, or 0. */
  between(a: number, b: number) {
    const row = this.pair(a, b);
    return row?.status === 'friends' ? Number(row.id) : 0;
  }

  /** This player's friends. `id` is the friendship, `player` must never reach a client. */
  of(playerId: number) {
    return this.game.db
      .prepare(
        `SELECT f.id, p.id AS player, p.name FROM friends f JOIN players p ON p.id = CASE WHEN f.asker = ?1 THEN f.answerer ELSE f.asker END
         WHERE (f.asker = ?1 OR f.answerer = ?1) AND f.status = 'friends' ORDER BY p.name COLLATE NOCASE, f.id`,
      )
      .all(playerId)
      .map((r) => ({ id: Number(r.id), player: Number(r.player), name: String(r.name) }));
  }

  waiting(playerId: number) {
    return Number(this.game.db.prepare("SELECT count(*) AS n FROM friends WHERE answerer = ? AND status = 'asked'").get(playerId)!.n);
  }

  private code(playerId: number): string {
    const row = this.game.db.prepare('SELECT code FROM friend_codes WHERE player_id = ?').get(playerId);
    if (row) return String(row.code);
    const code = Array.from({ length: 8 }, () => LETTERS[randomInt(LETTERS.length)]).join('');
    this.game.db.prepare('INSERT OR IGNORE INTO friend_codes (player_id, code) VALUES (?, ?)').run(playerId, code);
    return this.code(playerId);
  }

  list(playerId: number, inTown: (playerId: number) => boolean) {
    const rows = this.game.db
      .prepare(
        `SELECT f.id, f.asker, f.status, p.id AS other, p.name, (SELECT max(seen_at) FROM sessions WHERE player_id = p.id) AS seenAt
         FROM friends f JOIN players p ON p.id = CASE WHEN f.asker = ?1 THEN f.answerer ELSE f.asker END
         WHERE (f.asker = ?1 OR f.answerer = ?1) AND f.status <> 'declined' ORDER BY p.name COLLATE NOCASE, f.id`,
      )
      .all(playerId);
    const online = (seenAt: unknown) => Number(seenAt ?? 0) > this.game.now() - ONLINE_MS;
    return {
      code: this.code(playerId),
      friends: rows
        .filter((r) => r.status === 'friends')
        .map((r) => ({ id: r.id, name: r.name, status: inTown(Number(r.other)) ? 'town' : online(r.seenAt) ? 'online' : 'offline', helps: !this.game.helpers.refused(playerId, Number(r.other)) })),
      requests: rows.filter((r) => r.status === 'asked' && r.asker !== playerId).map((r) => ({ id: r.id, name: r.name })),
    };
  }

  addByCode(playerId: number, body: Params) {
    if (this.asks.blocked(String(playerId))) throw new GameError(429, 'too_many_requests');
    const code = typeof body.code === 'string' ? body.code.toUpperCase().replace(/[^A-Z0-9]/g, '') : '';
    const row = this.game.db.prepare('SELECT player_id FROM friend_codes WHERE code = ?').get(code);
    if (!row) {
      this.asks.add(String(playerId));
      throw new GameError(404, 'no_such_code');
    }
    return this.ask(playerId, Number(row.player_id));
  }

  /** `asked` is set only when the other player has something new to answer. */
  ask(playerId: number, other: number): { status: 'sent' | 'friends'; asked?: number } {
    if (other === playerId) throw new GameError(400, 'own_code');
    if (this.asks.blocked(String(playerId))) throw new GameError(429, 'too_many_requests');
    this.asks.add(String(playerId));
    const { db } = this.game;
    return this.game.transaction(() => {
      const row = this.pair(playerId, other);
      if (row?.status === 'friends') return { status: 'friends' };
      if (db.prepare('SELECT 1 FROM hidden_players WHERE (player_id = ?1 AND hidden_id = ?2) OR (player_id = ?2 AND hidden_id = ?1)').get(playerId, other))
        return { status: 'sent' };
      if (row?.status === 'asked' && row.answerer === playerId) {
        this.befriend(row, playerId);
        return { status: 'friends' };
      }
      if (row?.status === 'asked') return { status: 'sent' };
      // Whoever said no may still change their mind. The one who asked waits a week.
      if (row && row.asker === playerId && this.game.now() - row.at < QUIET_AFTER_NO_MS) return { status: 'sent' };
      this.needRoom(playerId);
      if (this.waiting(other) >= MAX_FRIENDS) return { status: 'sent' };
      if (row) db.prepare('DELETE FROM friends WHERE id = ?').run(row.id);
      db.prepare("INSERT INTO friends (asker, answerer, status, at) VALUES (?, ?, 'asked', ?)").run(playerId, other, this.game.now());
      return { status: 'sent', asked: other };
    });
  }

  accept(playerId: number, body: Params) {
    return this.game.transaction(() => {
      const row = this.mine(playerId, body);
      if (row?.status === 'friends') return { status: 'friends' };
      if (row?.status !== 'asked' || row.answerer !== playerId) throw new GameError(404, 'request_gone');
      this.befriend(row, playerId);
      return { status: 'friends' };
    });
  }

  /** Ends a friendship, or says no to a request. Repeating it is harmless. */
  remove(playerId: number, body: Params) {
    return this.game.transaction(() => {
      const row = this.mine(playerId, body);
      if (row?.status === 'asked' && row.answerer === playerId)
        this.game.db.prepare("UPDATE friends SET status = 'declined', at = ? WHERE id = ?").run(this.game.now(), row.id);
      else if (row?.status === 'friends') this.game.db.prepare('DELETE FROM friends WHERE id = ?').run(row.id);
      return { status: 'removed' };
    });
  }

  farm(playerId: number, body: Params) {
    const row = this.mine(playerId, body);
    if (row?.status !== 'friends') throw new GameError(404, 'not_friends');
    return { farm: this.game.ranks.visit(playerId, row.asker === playerId ? row.answerer : row.asker, true) };
  }

  /** For players who hide each other. Gifts between them that nobody opened are gone too. */
  forget(a: number, b: number) {
    this.game.db.prepare('DELETE FROM gifts WHERE opened_at IS NULL AND ((sender = ?1 AND receiver = ?2) OR (sender = ?2 AND receiver = ?1))').run(a, b);
    const row = this.pair(a, b);
    if (row) this.game.db.prepare('DELETE FROM friends WHERE id = ?').run(row.id);
  }

  private mine(playerId: number, body: Params) {
    if (!Number.isSafeInteger(body.id)) throw new GameError(400, 'bad_request');
    return this.game.db.prepare('SELECT * FROM friends WHERE id = ?1 AND (asker = ?2 OR answerer = ?2)').get(body.id as number, playerId) as Row | undefined;
  }

  private befriend(row: Row, playerId: number) {
    this.needRoom(playerId);
    this.needRoom(row.asker === playerId ? row.answerer : row.asker, 'friend_list_full');
    this.game.db.prepare("UPDATE friends SET status = 'friends', at = ? WHERE id = ?").run(this.game.now(), row.id);
  }

  private needRoom(playerId: number, error = 'too_many_friends') {
    const { n } = this.game.db.prepare("SELECT count(*) AS n FROM friends WHERE (asker = ?1 OR answerer = ?1) AND status = 'friends'").get(playerId)!;
    if (Number(n) >= MAX_FRIENDS) throw new GameError(409, error);
  }
}
