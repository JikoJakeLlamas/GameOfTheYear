import { catalog, type Game, GameError, type Params } from './game.ts';
import type { Finished } from './quests.ts';

export type AlbumCatalog = {
  /** Every kind of thing a player can grow, catch, find or make is on one page. A full page pays once and gives a title. */
  pages: { id: string; name: string; title: string; coins: number; items: string[] }[];
  /** Counted for as long as someone plays. Each level pays once and gives a title. */
  goals: { event: string; text: string; levels: { qty: number; coins: number; title: string }[] }[];
  /** For all pages together. */
  full: { title: string; coins: number };
};

export const ALBUM_SCHEMA = `
CREATE TABLE IF NOT EXISTS album (
  player_id INTEGER NOT NULL REFERENCES players(id),
  item TEXT NOT NULL,
  qty INTEGER NOT NULL, -- how many so far
  PRIMARY KEY (player_id, item)
) STRICT;
CREATE TABLE IF NOT EXISTS deeds (
  player_id INTEGER NOT NULL REFERENCES players(id),
  event TEXT NOT NULL,
  amount INTEGER NOT NULL,
  PRIMARY KEY (player_id, event)
) STRICT;
CREATE TABLE IF NOT EXISTS titles (
  player_id INTEGER NOT NULL REFERENCES players(id),
  id TEXT NOT NULL,
  worn INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (player_id, id)
) STRICT;`;

/** Ids are 'page:fish', 'reel:2' for the second level of a goal, or 'full'. */
export function allTitles(): Map<string, string> {
  const { pages, goals, full } = catalog.album;
  return new Map([
    ...goals.flatMap((g) => g.levels.map((level, i): [string, string] => [`${g.event}:${i + 1}`, level.title])),
    ...pages.map((page): [string, string] => [`page:${page.id}`, page.title]),
    ['full', full.title],
  ]);
}

/** Remembers everything a player ever grew, caught, found or made. Rewards are paid at once, like those of quests. */
export class Album {
  private game: Game;
  private titles = allTitles();

  constructor(game: Game) {
    this.game = game;
    game.moreActions.wear_title = (id, p) => this.wear(id, p);
  }

  /** Call inside a transaction. Says what is new in the album. */
  add(playerId: number, items: Record<string, number>): { found: string[]; finished: Finished[] } {
    const { pages, full } = catalog.album;
    const found: string[] = [];
    const finished: Finished[] = [];
    const had = this.items(playerId);
    for (const [item, qty] of Object.entries(items)) {
      if (qty <= 0 || !pages.some((page) => page.items.includes(item))) continue;
      this.game.db
        .prepare('INSERT INTO album (player_id, item, qty) VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET qty = qty + excluded.qty')
        .run(playerId, item, qty);
      if (!had[item]) found.push(item);
      had[item] = (had[item] ?? 0) + qty;
    }
    if (!found.length) return { found, finished };
    const isFull = (page: { items: string[] }) => page.items.every((item) => had[item]);
    for (const page of pages) if (isFull(page)) this.award(playerId, `page:${page.id}`, `Fill the page "${page.name}"`, page.coins, finished);
    if (pages.every(isFull)) this.award(playerId, 'full', 'Fill the whole collection', full.coins, finished);
    return { found, finished };
  }

  /** Call inside a transaction. */
  record(playerId: number, event: string, qty: number): Finished[] {
    const finished: Finished[] = [];
    const goal = catalog.album.goals.find((g) => g.event === event);
    if (!goal || qty <= 0) return finished;
    const { amount } = this.game.db
      .prepare('INSERT INTO deeds (player_id, event, amount) VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET amount = amount + excluded.amount RETURNING amount')
      .get(playerId, event, qty)!;
    for (const [i, level] of goal.levels.entries())
      if (Number(amount) >= level.qty) this.award(playerId, `${event}:${i + 1}`, `${goal.text}: ${level.qty.toLocaleString('en-US')}`, level.coins, finished);
    return finished;
  }

  private award(playerId: number, id: string, text: string, coins: number, finished: Finished[]) {
    const { changes } = this.game.db.prepare('INSERT OR IGNORE INTO titles (player_id, id) VALUES (?, ?)').run(playerId, id);
    if (!changes) return;
    this.game.db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(coins, playerId);
    finished.push({ text, reward: { coins }, title: this.titles.get(id)! });
  }

  private items(playerId: number): Record<string, number> {
    return Object.fromEntries(this.game.db.prepare('SELECT item, qty FROM album WHERE player_id = ?').all(playerId).map((r) => [String(r.item), Number(r.qty)]));
  }

  view(playerId: number) {
    const { db } = this.game;
    return {
      items: this.items(playerId),
      deeds: Object.fromEntries(db.prepare('SELECT event, amount FROM deeds WHERE player_id = ?').all(playerId).map((r) => [String(r.event), Number(r.amount)])),
      titles: db.prepare('SELECT id FROM titles WHERE player_id = ? ORDER BY rowid').all(playerId).map((r) => String(r.id)),
      worn: db.prepare('SELECT id FROM titles WHERE player_id = ? AND worn = 1').get(playerId)?.id ?? null,
    };
  }

  /** What stands under the name, for other players to see. */
  worn(playerId: number) {
    const row = this.game.db.prepare('SELECT id FROM titles WHERE player_id = ? AND worn = 1').get(playerId);
    return this.titles.get(String(row?.id)) ?? '';
  }

  /** Null takes the title off. */
  private wear(playerId: number, p: Params) {
    const { db } = this.game;
    if (p.title !== null && !(typeof p.title === 'string' && db.prepare('SELECT 1 FROM titles WHERE player_id = ? AND id = ?').get(playerId, p.title))) throw new GameError(400, 'bad_request');
    db.prepare('UPDATE titles SET worn = (id IS ?) WHERE player_id = ?').run(p.title, playerId);
    return { title: this.worn(playerId) };
  }
}
