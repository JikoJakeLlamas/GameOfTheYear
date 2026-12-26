import { randomBytes, randomInt, timingSafeEqual } from 'node:crypto';
import type { Facebook } from './facebook.ts';
import { type Game, GameError, hash, type Params, validToken } from './game.ts';
import { Limiter } from './limiter.ts';
import type { Mailer } from './mailer.ts';

const CODE_MS = 10 * 60_000;
const CODE_TRIES = 5;
const RESEND_MS = 45_000;
const CODES_PER_HOUR = 8;
const PENDING_MS = 60 * 60_000;

const SCHEMA = `
CREATE TABLE IF NOT EXISTS login_codes (
  id INTEGER PRIMARY KEY,
  token_hash TEXT NOT NULL, -- a code only works on the device that asked for it
  provider TEXT NOT NULL,
  subject TEXT NOT NULL,
  label TEXT NOT NULL,
  code_hash TEXT NOT NULL,
  sent_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  tries INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE INDEX IF NOT EXISTS login_codes_by_token ON login_codes (token_hash);`;

type Identity = { provider: string; subject: string; label: string };

/**
 * Sign-in without passwords. Email and Facebook both end in a six-digit code typed into the game.
 * For Facebook the code is shown in the browser after login. That stops someone from sending a player
 * a login link and having the player's account open on the sender's device.
 */
export class Accounts {
  private game: Game;
  private mailer: Mailer;
  private facebook: Facebook | null;
  private facebookStates = new Map<string, { tokenHash: string; expires: number; web: string | null }>();
  private perIp: Limiter;

  constructor(game: Game, mailer: Mailer, facebook: Facebook | null) {
    this.game = game;
    this.mailer = mailer;
    this.facebook = facebook;
    this.perIp = new Limiter(20, 60 * 60_000, game.now);
    game.db.exec(SCHEMA);
    game.db.prepare('DELETE FROM login_codes WHERE expires_at < ?').run(game.now() - 60 * 60_000);
    game.db.prepare('DELETE FROM pending_identities WHERE expires_at < ?').run(game.now());
    game.db.prepare("DELETE FROM faces WHERE taken_at < ? AND subject NOT IN (SELECT subject FROM identities WHERE provider = 'facebook')").run(game.now() - PENDING_MS);
    game.beforeDelete.push((id) => void game.db.prepare("DELETE FROM faces WHERE subject IN (SELECT subject FROM identities WHERE provider = 'facebook' AND player_id = ?)").run(id));
  }

  config() {
    return { email: this.mailer.off ? 'off' : this.mailer.live ? 'live' : 'test', facebook: this.facebook !== null };
  }

  async requestEmailCode(token: string, body: Params, ip: string) {
    if (this.mailer.off) throw new GameError(503, 'mail_off');
    const tokenHash = validToken(token);
    const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
    if (email.length > 254 || !/^[^\s@<>"',;:()[\]\\]+@[^\s@<>"',;:()[\]\\]+\.[a-z\d-]{2,}$/.test(email)) throw new GameError(400, 'bad_email');
    const now = this.game.now();
    const sent = this.game.db
      .prepare("SELECT count(*) AS n, max(sent_at) AS last FROM login_codes WHERE provider = 'email' AND subject = ? AND sent_at > ?")
      .get(email, now - 60 * 60_000)!;
    if (sent.last !== null && now - Number(sent.last) < RESEND_MS) throw new GameError(429, 'code_just_sent');
    if (Number(sent.n) >= CODES_PER_HOUR || this.perIp.blocked(ip)) throw new GameError(429, 'too_many_codes');
    this.perIp.add(ip);
    const { id, code } = this.makeCode(tokenHash, { provider: 'email', subject: email, label: email });
    try {
      await this.mailer.sendCode(email, code);
    } catch (e) {
      console.error('Could not send email:', e instanceof Error ? e.message : e);
      this.game.db.prepare('DELETE FROM login_codes WHERE id = ?').run(id);
      throw new GameError(502, 'mail_failed');
    }
    return { sent: true };
  }

  /** home is the address of the website the player is on. They come back to it without typing a code. In the app it is null. */
  startFacebook(token: string, home: string | null = null) {
    if (!this.facebook) throw new GameError(503, 'facebook_off');
    const tokenHash = validToken(token);
    const now = this.game.now();
    for (const [state, s] of this.facebookStates) if (s.expires < now) this.facebookStates.delete(state);
    if (this.facebookStates.size > 5000) throw new GameError(429, 'slow_down');
    const state = randomBytes(24).toString('hex');
    this.facebookStates.set(state, { tokenHash, expires: now + CODE_MS, web: home });
    return { url: this.facebook.loginUrl(state) };
  }

  /** The website where the login that comes back began, or null for the app. */
  homeOf(state: string) {
    return this.facebookStates.get(state)?.web ?? null;
  }

  /** Called by the browser when Facebook sends the player back. Returns the code to show. */
  async finishFacebook(state: string, facebookCode: string): Promise<string> {
    const started = this.facebookStates.get(state);
    this.facebookStates.delete(state);
    if (!this.facebook || !started || started.expires < this.game.now() || !facebookCode) throw new GameError(400, 'login_expired');
    const user = await this.facebook.identify(facebookCode);
    const { db } = this.game;
    // The newest picture, or none if they took it away.
    if (user.picture) db.prepare('INSERT OR REPLACE INTO faces (subject, picture, taken_at) VALUES (?, ?, ?)').run(user.id, user.picture, this.game.now());
    else db.prepare('DELETE FROM faces WHERE subject = ?').run(user.id);
    return this.makeCode(started.tokenHash, { provider: 'facebook', subject: user.id, label: user.name.slice(0, 60) }).code;
  }

  /**
   * signed_in: this device now opens the farm that owns the account.
   * linked: the current farm is saved to the account.
   * new: nobody uses the account yet; the next registration on this device gets it.
   * in_use: the account has another farm than the one open here. Send again with switch: true to open that one.
   */
  // A code stays valid for its ten minutes on its own device, so a lost reply can be retried.
  verify(token: string, body: Params) {
    const tokenHash = validToken(token);
    const code = typeof body.code === 'string' ? body.code.replace(/\s/g, '') : '';
    const { db } = this.game;
    const row = db
      .prepare('SELECT * FROM login_codes WHERE token_hash = ? AND expires_at > ? ORDER BY id DESC LIMIT 1')
      .get(tokenHash, this.game.now());
    if (!row) throw new GameError(400, 'code_expired');
    if (Number(row.tries) >= CODE_TRIES) throw new GameError(429, 'code_expired');
    // Counted outside the transaction below, so a failed try is never rolled back.
    db.prepare('UPDATE login_codes SET tries = tries + 1 WHERE id = ?').run(row.id);
    if (!timingSafeEqual(Buffer.from(hash(`${tokenHash}:${code}`)), Buffer.from(String(row.code_hash)))) throw new GameError(400, 'wrong_code');

    const who: Identity = { provider: String(row.provider), subject: String(row.subject), label: String(row.label) };
    return this.game.transaction(() => {
      const current = this.game.sessionPlayer(tokenHash);
      const found = db.prepare('SELECT player_id FROM identities WHERE provider = ? AND subject = ?').get(who.provider, who.subject);
      const owner = found ? Number(found.player_id) : null;
      if (owner !== null && current !== null && owner !== current && body.switch !== true)
        return { status: 'in_use', name: this.game.state(owner).name };
      if (owner !== null) {
        this.game.checkSuspended(owner);
        this.game.startSession(tokenHash, owner);
        return { status: 'signed_in', state: this.game.state(owner) };
      }
      if (current === null) {
        db.prepare('INSERT OR REPLACE INTO pending_identities (token_hash, provider, subject, label, expires_at) VALUES (?, ?, ?, ?, ?)').run(
          tokenHash, who.provider, who.subject, who.label, this.game.now() + PENDING_MS,
        );
        return { status: 'new' };
      }
      if (db.prepare('SELECT 1 FROM identities WHERE player_id = ? AND provider = ?').get(current, who.provider))
        throw new GameError(409, 'already_linked');
      db.prepare('INSERT INTO identities (provider, subject, player_id, label, created_at) VALUES (?, ?, ?, ?, ?)').run(
        who.provider, who.subject, current, who.label, this.game.now(),
      );
      return { status: 'linked', state: this.game.state(current) };
    });
  }

  /** The Facebook picture of this player, for their own screen only. */
  picture(playerId: number) {
    const row = this.game.db.prepare("SELECT picture FROM faces JOIN identities ON provider = 'facebook' AND identities.subject = faces.subject WHERE player_id = ?").get(playerId);
    return { picture: row ? Buffer.from(row.picture as Uint8Array).toString('base64') : null };
  }

  signOut(token: string) {
    const tokenHash = validToken(token);
    const player = this.game.sessionPlayer(tokenHash);
    // A guest farm has no other way back in, so refuse to throw away its only key.
    if (player !== null && !this.game.db.prepare('SELECT 1 FROM identities WHERE player_id = ?').get(player)) throw new GameError(409, 'guest_farm');
    this.game.db.prepare('DELETE FROM sessions WHERE token_hash = ?').run(tokenHash);
    this.game.db.prepare('DELETE FROM login_codes WHERE token_hash = ?').run(tokenHash);
    return { signedOut: true };
  }

  /** Works for guests and suspended players too: everyone may have their data erased. */
  deleteAccount(token: string, body: Params) {
    const tokenHash = validToken(token);
    if (body.confirm !== 'DELETE') throw new GameError(400, 'not_confirmed');
    const player = this.game.sessionPlayer(tokenHash);
    if (player === null) throw new GameError(401, 'unauthorized');
    const { db } = this.game;
    // Codes and unfinished sign-ups hold the email address as well.
    for (const table of ['login_codes', 'pending_identities'])
      db.prepare(
        `DELETE FROM ${table} WHERE token_hash IN (SELECT token_hash FROM sessions WHERE player_id = ?)
           OR (provider, subject) IN (SELECT provider, subject FROM identities WHERE player_id = ?)`,
      ).run(player, player);
    this.game.deletePlayer(player);
    return { deleted: true };
  }

  private makeCode(tokenHash: string, who: Identity) {
    const code = String(randomInt(1_000_000)).padStart(6, '0');
    const now = this.game.now();
    const { lastInsertRowid } = this.game.db
      .prepare('INSERT INTO login_codes (token_hash, provider, subject, label, code_hash, sent_at, expires_at) VALUES (?, ?, ?, ?, ?, ?, ?)')
      .run(tokenHash, who.provider, who.subject, who.label, hash(`${tokenHash}:${code}`), now, now + CODE_MS);
    return { id: Number(lastInsertRowid), code };
  }
}
