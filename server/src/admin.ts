import { randomBytes, scryptSync, timingSafeEqual } from 'node:crypto';
import { catalog, type Game, GameError, hash, type Params } from './game.ts';
import { Limiter } from './limiter.ts';
import { isGoods } from './pets.ts';

const SESSION_MS = 12 * 60 * 60_000;
const ACTIVE_MS = 150_000; // the game checks in every 60 seconds while open
const DAY = 86_400_000;
const PAGE = 50;

const SCHEMA = `
CREATE TABLE IF NOT EXISTS admins (
  id INTEGER PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  salt TEXT NOT NULL,
  password_hash TEXT NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS admin_sessions (
  token_hash TEXT PRIMARY KEY,
  admin_id INTEGER NOT NULL REFERENCES admins(id),
  expires_at INTEGER NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS admin_log (
  id INTEGER PRIMARY KEY,
  admin_id INTEGER NOT NULL REFERENCES admins(id),
  player_id INTEGER NOT NULL, -- kept as a bare number after the player is erased
  action TEXT NOT NULL,
  reason TEXT NOT NULL,
  at INTEGER NOT NULL
) STRICT;`;

const scrypt = (password: string, salt: string) => scryptSync(password, salt, 64, { N: 32768, maxmem: 64 * 1024 * 1024 });

/** Lets the owner look at players and suspend them. Admins are separate from players. */
export class Admin {
  private game: Game;
  private failures: Limiter;

  constructor(game: Game) {
    this.game = game;
    this.failures = new Limiter(5, 15 * 60_000, game.now);
    game.db.exec(SCHEMA);
    game.db.prepare('DELETE FROM admin_sessions WHERE expires_at < ?').run(game.now());
  }

  exists() {
    return this.game.db.prepare('SELECT 1 FROM admins').get() !== undefined;
  }

  /** Creates an admin, or sets a new password and signs that admin out everywhere. */
  setPassword(rawEmail: string, password: string) {
    const email = rawEmail.trim().toLowerCase();
    if (!/^\S+@\S+\.\S+$/.test(email)) throw new GameError(400, 'bad_email');
    if (password.length < 10) throw new GameError(400, 'short_password');
    const salt = randomBytes(16).toString('hex');
    this.game.db
      .prepare('INSERT INTO admins (email, salt, password_hash) VALUES (?, ?, ?) ON CONFLICT (email) DO UPDATE SET salt = excluded.salt, password_hash = excluded.password_hash')
      .run(email, salt, scrypt(password, salt).toString('hex'));
    this.game.db.prepare('DELETE FROM admin_sessions WHERE admin_id = (SELECT id FROM admins WHERE email = ?)').run(email);
  }

  login(body: Params, ip: string): string {
    if (this.failures.blocked(ip)) throw new GameError(429, 'too_many_tries');
    const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
    const password = typeof body.password === 'string' ? body.password.slice(0, 200) : '';
    const row = this.game.db.prepare('SELECT * FROM admins WHERE email = ?').get(email);
    const expected = Buffer.from(String(row?.password_hash ?? '00'.repeat(64)), 'hex');
    // Hash even for unknown emails, so timing does not reveal which ones exist.
    if (!timingSafeEqual(scrypt(password, String(row?.salt ?? 'none')), expected) || !row) {
      this.failures.add(ip);
      throw new GameError(401, 'wrong_login');
    }
    this.failures.clear(ip);
    const token = randomBytes(32).toString('hex');
    this.game.db.prepare('INSERT INTO admin_sessions (token_hash, admin_id, expires_at) VALUES (?, ?, ?)').run(hash(token), row.id, this.game.now() + SESSION_MS);
    return token;
  }

  logout(token: string) {
    this.game.db.prepare('DELETE FROM admin_sessions WHERE token_hash = ?').run(hash(token));
  }

  authenticate(token: string): number {
    const row = this.game.db.prepare('SELECT admin_id FROM admin_sessions WHERE token_hash = ? AND expires_at > ?').get(hash(token), this.game.now());
    if (!row) throw new GameError(401, 'unauthorized');
    return Number(row.admin_id);
  }

  /** The player sees the reason. Their farm is kept, and restore undoes this fully. */
  suspend(adminId: number, playerId: number, body: Params) {
    const reason = typeof body.reason === 'string' ? body.reason.trim() : '';
    if (reason.length < 3 || reason.length > 200) throw new GameError(400, 'bad_reason');
    this.setSuspended(adminId, playerId, 'suspend', reason);
    return this.player(playerId);
  }

  restore(adminId: number, playerId: number) {
    this.setSuspended(adminId, playerId, 'restore', '');
    return this.player(playerId);
  }

  /** Replaces an unsuitable name and closes the reports about it. */
  rename(adminId: number, playerId: number) {
    this.game.transaction(() => {
      const row = this.game.db.prepare('SELECT name FROM players WHERE id = ?').get(playerId);
      if (!row) throw new GameError(404, 'not_found');
      this.game.db.prepare('UPDATE players SET name = ?, rev = rev + 1 WHERE id = ?').run(`Farmer ${playerId}`.slice(0, 16), playerId);
      this.game.db.prepare('DELETE FROM reports WHERE player_id = ?').run(playerId);
      this.log(adminId, playerId, 'rename', String(row.name));
    });
    return this.player(playerId);
  }

  /** Gives something that was paid with real money, or takes it back. The note says how it was paid. */
  paid(adminId: number, playerId: number, body: Params) {
    const reason = typeof body.reason === 'string' ? body.reason.trim() : '';
    if (typeof body.on !== 'boolean' || !isGoods(body.what)) throw new GameError(400, 'bad_request');
    if (reason.length < 3 || reason.length > 200) throw new GameError(400, 'bad_reason');
    const { what, on } = body;
    this.game.transaction(() => {
      if (!this.game.db.prepare('SELECT 1 FROM players WHERE id = ?').get(playerId)) throw new GameError(404, 'not_found');
      this.game.pets.setPaid(playerId, what, on);
      this.log(adminId, playerId, on ? 'paid' : 'unpaid', `${what}: ${reason}`);
    });
    return this.player(playerId);
  }

  /** Adds LlamaCash that was paid another way, or takes back what was refunded. */
  cash(adminId: number, playerId: number, body: Params) {
    const reason = typeof body.reason === 'string' ? body.reason.trim() : '';
    if (reason.length < 3 || reason.length > 200) throw new GameError(400, 'bad_reason');
    this.game.transaction(() => {
      if (!this.game.db.prepare('SELECT 1 FROM players WHERE id = ?').get(playerId)) throw new GameError(404, 'not_found');
      this.game.wallet.adjust(playerId, body.amount);
      this.log(adminId, playerId, 'cash', `${body.amount}: ${reason}`);
    });
    return this.player(playerId);
  }

  /** The reported name is fine. */
  dismiss(adminId: number, playerId: number) {
    this.game.transaction(() => {
      const { changes } = this.game.db.prepare('DELETE FROM reports WHERE player_id = ?').run(playerId);
      if (changes) this.log(adminId, playerId, 'dismiss', '');
    });
    return this.player(playerId);
  }

  private log(adminId: number, playerId: number, action: string, reason: string) {
    this.game.db
      .prepare('INSERT INTO admin_log (admin_id, player_id, action, reason, at) VALUES (?, ?, ?, ?, ?)')
      .run(adminId, playerId, action, reason, this.game.now());
  }

  private setSuspended(adminId: number, playerId: number, action: 'suspend' | 'restore', reason: string) {
    this.game.transaction(() => {
      const r = this.game.db.prepare('UPDATE players SET suspended_reason = ? WHERE id = ?').run(action === 'suspend' ? reason : null, playerId);
      if (r.changes !== 1) throw new GameError(404, 'not_found');
      this.log(adminId, playerId, action, reason);
    });
  }

  overview(services: object) {
    const now = this.game.now();
    const count = (sql: string, ...args: number[]) => Number(this.game.db.prepare(sql).get(...args)!.n);
    const seen = 'SELECT count(DISTINCT player_id) AS n FROM sessions WHERE seen_at > ?';
    return {
      services,
      activeNow: count(seen, now - ACTIVE_MS),
      activeDay: count(seen, now - DAY),
      activeWeek: count(seen, now - 7 * DAY),
      newDay: count('SELECT count(*) AS n FROM players WHERE created_at > ?', now - DAY),
      reported: count('SELECT count(DISTINCT player_id) AS n FROM reports'),
      total: count('SELECT count(*) AS n FROM players'),
      guests: count('SELECT count(*) AS n FROM players WHERE id NOT IN (SELECT player_id FROM identities)'),
    };
  }

  players(query: URLSearchParams) {
    const search = (query.get('search') ?? '').slice(0, 100);
    const like = `%${search.replace(/[\\%_]/g, '\\$&')}%`;
    const activeOnly = query.get('active') === '1' ? 1 : 0;
    const reportedOnly = query.get('reported') === '1' ? 1 : 0;
    const page = Math.max(0, Number.parseInt(query.get('page') ?? '0', 10) || 0);
    const rows = this.game.db
      .prepare(
        `SELECT * FROM (
           SELECT p.id, p.name, p.coins, p.created_at AS createdAt, p.suspended_reason AS suspended,
             (SELECT count(*) FROM reports WHERE player_id = p.id) AS reports,
             (SELECT max(seen_at) FROM sessions WHERE player_id = p.id) AS seenAt,
             (SELECT label FROM identities WHERE player_id = p.id AND provider = 'email') AS email,
             (SELECT label FROM identities WHERE player_id = p.id AND provider = 'facebook') AS facebook
           FROM players p)
         WHERE (name LIKE ? ESCAPE '\\' OR email LIKE ? ESCAPE '\\' OR facebook LIKE ? ESCAPE '\\' OR CAST(id AS TEXT) = ?)
           AND (? = 0 OR seenAt > ?) AND (? = 0 OR reports > 0)
         ORDER BY seenAt DESC, id DESC LIMIT ? OFFSET ?`,
      )
      .all(like, like, like, search, activeOnly, this.game.now() - ACTIVE_MS, reportedOnly, PAGE + 1, page * PAGE);
    return {
      more: rows.length > PAGE,
      players: rows.slice(0, PAGE).map((r) => ({ ...r, active: Number(r.seenAt ?? 0) > this.game.now() - ACTIVE_MS })),
    };
  }

  player(id: number) {
    const row = this.game.db.prepare('SELECT created_at, suspended_reason FROM players WHERE id = ?').get(id);
    if (!row) throw new GameError(404, 'not_found');
    const s = this.game.state(id);
    return {
      id,
      createdAt: Number(row.created_at),
      suspended: row.suspended_reason,
      history: this.game.db.prepare('SELECT action, reason, at FROM admin_log WHERE player_id = ? ORDER BY id DESC LIMIT 20').all(id),
      reports: this.game.db.prepare('SELECT name, at, said FROM reports LEFT JOIN reported_words USING (reporter_id, player_id) WHERE player_id = ? ORDER BY at DESC LIMIT 50').all(id),
      name: s.name,
      coins: s.coins,
      savings: s.bank.saved,
      cash: s.cash,
      topups: this.game.db.prepare('SELECT pesos, reference, payment, opened_at AS openedAt, paid_at AS paidAt FROM topups WHERE player_id = ? ORDER BY id DESC LIMIT 50').all(id),
      account: s.account,
      paid: { license: s.petRules.licensed ? 1 : 0, dog: s.petRules.paid.dog, cat: s.petRules.paid.cat } as Record<string, number>,
      devices: this.game.db.prepare('SELECT created_at AS since, seen_at AS seenAt FROM sessions WHERE player_id = ? ORDER BY seen_at DESC').all(id),
      crops: s.plantings.length,
      items: Object.entries(s.inventory).map(([item, qty]) => ({ name: catalog.items[item]?.name ?? item, qty })),
      animals: s.animals.map((a) => ({ kind: catalog.animals[String(a.kind)]?.name ?? a.kind, name: a.name, bornAt: a.bornAt, grown: Number(a.grownAt) <= this.game.now() })),
    };
  }
}
