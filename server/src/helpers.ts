import { catalog, type Game, GameError, type Params } from './game.ts';

export type HelpCatalog = {
  waterSaves: number; // the part of the waiting time that watering takes away
  perDay: number; // how often one player can help in a day
  paid: number; // the first few of those give a coin each
};

export const HELP_SCHEMA = `
CREATE TABLE IF NOT EXISTS help_closed (player_id INTEGER PRIMARY KEY REFERENCES players(id)) STRICT; -- wants no help at all
CREATE TABLE IF NOT EXISTS help_refused (
  owner INTEGER NOT NULL REFERENCES players(id),
  friend INTEGER NOT NULL REFERENCES players(id),
  PRIMARY KEY (owner, friend)
) STRICT;
CREATE TABLE IF NOT EXISTS help_log ( -- until the owner has seen it
  owner INTEGER NOT NULL REFERENCES players(id),
  helper INTEGER NOT NULL REFERENCES players(id),
  watered INTEGER NOT NULL,
  harvested INTEGER NOT NULL,
  PRIMARY KEY (owner, helper)
) STRICT;
CREATE TABLE IF NOT EXISTS help_days (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  day INTEGER NOT NULL,
  amount INTEGER NOT NULL
) STRICT;`;

/** Friends water and harvest while they visit. Whatever they harvest goes into the owner's bag, so nothing can be taken. */
export class Helpers {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.help = (id, p) => this.help(id, p);
    game.moreActions.set_help = (id, p) => this.setHelp(id, p.open);
    game.moreActions.set_helper = (id, p) => this.setHelper(id, p);
    game.moreActions.thank_helpers = (id) => {
      game.db.prepare('DELETE FROM help_log WHERE owner = ?').run(id);
      return {};
    };
    game.beforeDelete.push((id) => {
      for (const sql of ['help_closed WHERE player_id = ?1', 'help_days WHERE player_id = ?1', 'help_refused WHERE owner = ?1 OR friend = ?1', 'help_log WHERE owner = ?1 OR helper = ?1'])
        game.db.prepare(`DELETE FROM ${sql}`).run(id);
    });
  }

  /** Only friends, and only while the owner agrees. */
  may(owner: number, helper: number) {
    return Boolean(
      this.game.db
        .prepare(
          `SELECT 1 FROM friends WHERE min(asker, answerer) = min(?1, ?2) AND max(asker, answerer) = max(?1, ?2) AND status = 'friends'
           AND NOT EXISTS (SELECT 1 FROM help_closed WHERE player_id = ?1)
           AND NOT EXISTS (SELECT 1 FROM help_refused WHERE owner = ?1 AND friend = ?2)`,
        )
        .get(owner, helper),
    );
  }

  refused(owner: number, friend: number) {
    return Boolean(this.game.db.prepare('SELECT 1 FROM help_refused WHERE owner = ? AND friend = ?').get(owner, friend));
  }

  /** For the owner: the setting, and who helped since they last said thank you. */
  view(playerId: number) {
    const { db } = this.game;
    return {
      open: !db.prepare('SELECT 1 FROM help_closed WHERE player_id = ?').get(playerId),
      log: db
        .prepare('SELECT p.name, l.watered, l.harvested FROM help_log l JOIN players p ON p.id = l.helper WHERE l.owner = ? ORDER BY l.watered + l.harvested DESC, p.id')
        .all(playerId)
        .map((r) => ({ name: String(r.name), watered: Number(r.watered), harvested: Number(r.harvested) })),
    };
  }

  /** How much help is in the log, so an open game can notice more of it. */
  waiting(playerId: number) {
    return Number(this.game.db.prepare('SELECT coalesce(sum(watered + harvested), 0) AS n FROM help_log WHERE owner = ?').get(playerId)!.n);
  }

  private setHelp(playerId: number, open: Params[string]) {
    if (typeof open !== 'boolean') throw new GameError(400, 'bad_request');
    if (open) this.game.db.prepare('DELETE FROM help_closed WHERE player_id = ?').run(playerId);
    else this.game.db.prepare('INSERT OR IGNORE INTO help_closed (player_id) VALUES (?)').run(playerId);
    return { open };
  }

  /** `friend` is the id of the friendship, as in the friend list. */
  private setHelper(playerId: number, { friend, ok }: Params) {
    if (typeof ok !== 'boolean' || !Number.isInteger(friend)) throw new GameError(400, 'bad_request');
    const row = this.game.db
      .prepare("SELECT CASE WHEN asker = ?1 THEN answerer ELSE asker END AS other FROM friends WHERE id = ?2 AND (asker = ?1 OR answerer = ?1) AND status = 'friends'")
      .get(playerId, friend as number);
    if (!row) throw new GameError(404, 'request_gone');
    if (ok) this.game.db.prepare('DELETE FROM help_refused WHERE owner = ? AND friend = ?').run(playerId, row.other!);
    else this.game.db.prepare('INSERT OR IGNORE INTO help_refused (owner, friend) VALUES (?, ?)').run(playerId, row.other!);
    return { ok };
  }

  private help(helper: number, p: Params) {
    const { db } = this.game;
    const owner = this.game.ranks.visitedBy(helper);
    if (owner === undefined || owner === helper || !this.may(owner, helper) || !this.game.publicFarm(owner, true)) throw new GameError(409, 'cannot_help');
    const { perDay, paid } = catalog.help;
    const today = this.game.dayStart();
    const row = db.prepare('SELECT day, amount FROM help_days WHERE player_id = ?').get(helper);
    const before = row?.day === today ? Number(row.amount) : 0;
    if (before >= perDay) throw new GameError(409, 'helped_enough');
    const { what, x, y } = p;
    // The names differ from other actions on purpose: nothing here counts as the helper's own harvest.
    let done: { watered: number; harvested: number; more: object };
    if (what === 'water') done = { watered: 1, harvested: 0, more: this.water(owner, x, y) };
    else if (what === 'harvest' || what === 'pick') {
      const tiles = () => db.prepare('SELECT x, y FROM plantings WHERE player_id = ?').all(owner).map((r) => ({ x: Number(r.x), y: Number(r.y) }));
      const had = tiles();
      const { item, qty } = this.game.harvestFor(owner, what, { x: x!, y: y! });
      const left = new Set(tiles().map((t) => `${t.x},${t.y}`));
      const gone = had.filter((t) => !left.has(`${t.x},${t.y}`));
      const tree = what === 'pick' ? { readyAt: Number(db.prepare('SELECT ready_at FROM trees WHERE player_id = ? AND x = ? AND y = ?').get(owner, x as number, y as number)!.ready_at) } : {};
      done = { watered: 0, harvested: Math.max(1, gone.length), more: { produce: item, amount: qty, gone, ...tree } };
    } else throw new GameError(400, 'bad_request');
    db.prepare(
      `INSERT INTO help_log (owner, helper, watered, harvested) VALUES (?, ?, ?, ?)
       ON CONFLICT DO UPDATE SET watered = watered + excluded.watered, harvested = harvested + excluded.harvested`,
    ).run(owner, helper, done.watered, done.harvested);
    db.prepare('INSERT OR REPLACE INTO help_days (player_id, day, amount) VALUES (?, ?, ?)').run(helper, today, before + 1);
    db.prepare('UPDATE players SET rev = rev + 1 WHERE id = ?').run(owner);
    const coins = before < paid ? 1 : 0;
    if (coins) db.prepare('UPDATE players SET coins = coins + 1 WHERE id = ?').run(helper);
    return { what, x, y, coins, ...done.more };
  }

  /** Once for each crop. */
  private water(owner: number, x: Params[string], y: Params[string]) {
    if (!Number.isInteger(x) || !Number.isInteger(y)) throw new GameError(400, 'bad_tile');
    const at = [owner, x as number, y as number] as const;
    const row = this.game.db.prepare('SELECT ready_at, watered FROM plantings WHERE player_id = ? AND x = ? AND y = ?').get(...at);
    if (!row) throw new GameError(409, 'nothing_planted');
    if (row.watered) throw new GameError(409, 'already_watered');
    const wait = Number(row.ready_at) - this.game.now();
    if (wait <= 0) throw new GameError(409, 'already_ripe');
    const savedMs = Math.floor(wait * catalog.help.waterSaves);
    this.game.db.prepare('UPDATE plantings SET ready_at = ready_at - ?, watered = 1 WHERE player_id = ? AND x = ? AND y = ?').run(savedMs, ...at);
    return { savedMs, readyAt: Number(row.ready_at) - savedMs };
  }
}
