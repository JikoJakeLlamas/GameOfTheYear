import type { Friends } from './friends.ts';
import { catalog, type Game, GameError, type Params } from './game.ts';

const KEEP_OPENED_MS = 7 * 86_400_000;
const SENT_SHOWN = 5;

/**
 * Gifts between friends: something grown, caught or made, with a ready-made note. Free text is never passed between players.
 * A gift leaves the sender's bag at once and waits in the mailbox until it is opened.
 */
export class Post {
  private game: Game;
  private friends: Friends;
  /** Called with the receiver of a new gift. */
  onGift: (playerId: number) => void = () => {};

  constructor(game: Game, friends: Friends) {
    this.game = game;
    this.friends = friends;
    game.moreActions.send_gift = (id, p) => this.send(id, p);
    game.moreActions.open_gift = (id, p) => this.open(id, p);
    game.beforeDelete.push((id) => {
      game.db.prepare('DELETE FROM gifts WHERE receiver = ?').run(id);
      // What was already given stays given, without a name.
      game.db.prepare('UPDATE gifts SET sender = NULL WHERE sender = ?').run(id);
    });
  }

  /** The mailbox, what became of the latest gifts, and who can get one today. */
  view(playerId: number) {
    const { db } = this.game;
    const today = this.game.dayStart();
    const mine = this.friends.of(playerId);
    const given = new Set(db.prepare('SELECT receiver FROM gifts WHERE sender = ? AND at >= ?').all(playerId, today).map((r) => Number(r.receiver)));
    return {
      gifts: db
        .prepare('SELECT g.id, p.name AS "from", item, qty, note, at FROM gifts g LEFT JOIN players p ON p.id = sender WHERE receiver = ? AND opened_at IS NULL ORDER BY g.id')
        .all(playerId),
      sent: db
        .prepare('SELECT p.name AS "to", item, qty, opened_at IS NOT NULL AS opened FROM gifts g JOIN players p ON p.id = receiver WHERE sender = ? ORDER BY g.id DESC LIMIT ?')
        .all(playerId, SENT_SHOWN)
        .map((r) => ({ ...r, opened: r.opened === 1 })),
      friends: mine.map((f) => ({ id: f.id, name: f.name, given: given.has(f.player) })),
      left: Math.max(0, catalog.post.perDay - this.sentToday(playerId)),
    };
  }

  private sentToday(playerId: number) {
    return Number(this.game.db.prepare('SELECT count(*) AS n FROM gifts WHERE sender = ? AND at >= ?').get(playerId, this.game.dayStart())!.n);
  }

  private send(playerId: number, p: Params) {
    const { db } = this.game;
    const { perDay, most, mailbox, notes } = catalog.post;
    const { item, qty, note } = p;
    if (typeof item !== 'string' || !Object.hasOwn(catalog.items, item) || catalog.items[item].sellPrice === undefined) throw new GameError(400, 'not_a_gift');
    if (!Number.isInteger(qty) || (qty as number) < 1 || (qty as number) > most) throw new GameError(400, 'bad_quantity');
    if (typeof note !== 'string' || !Object.hasOwn(notes, note)) throw new GameError(400, 'unknown_note');
    const friend = this.friends.of(playerId).find((f) => f.id === p.friend);
    if (!friend) throw new GameError(404, 'not_friends');
    // Counted by player, so ending a friendship and starting it again gives no extra gifts.
    if (db.prepare('SELECT 1 FROM gifts WHERE sender = ? AND receiver = ? AND at >= ?').get(playerId, friend.player, this.game.dayStart())) throw new GameError(409, 'already_given');
    if (this.sentToday(playerId) >= perDay) throw new GameError(409, 'no_gifts_left');
    if (this.game.giftsWaiting(friend.player) >= mailbox) throw new GameError(409, 'mailbox_full');
    this.game.takeItem(playerId, item, qty as number);
    const now = this.game.now();
    db.prepare('DELETE FROM gifts WHERE opened_at < ? AND at < ?').run(now - KEEP_OPENED_MS, now - KEEP_OPENED_MS);
    db.prepare('INSERT INTO gifts (sender, receiver, item, qty, note, at) VALUES (?, ?, ?, ?, ?, ?)').run(playerId, friend.player, item, qty as number, note, now);
    this.onGift(friend.player);
    return { kind: 'gift', to: friend.name };
  }

  private open(playerId: number, p: Params) {
    if (!Number.isSafeInteger(p.gift)) throw new GameError(400, 'bad_request');
    const row = this.game.db
      .prepare('UPDATE gifts SET opened_at = ? WHERE id = ? AND receiver = ? AND opened_at IS NULL RETURNING item, qty')
      .get(this.game.now(), p.gift as number, playerId);
    if (!row) throw new GameError(404, 'gift_gone');
    this.game.addItem(playerId, String(row.item), Number(row.qty));
    return { item: String(row.item), qty: Number(row.qty) };
  }
}
