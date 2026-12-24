import { catalog, type Game, GameError, type Params } from './game.ts';

export type ShowCatalog = {
  votesPerDay: number;
  prizes: number[]; // coins for the first, second and third place
  perPage: number;
};
type Look = { kind: string; fur: string; coat?: string; cloth?: number };

export const SHOW_SCHEMA = `
CREATE TABLE IF NOT EXISTS show_entries ( -- how the animal looked when it entered
  week INTEGER NOT NULL,
  player_id INTEGER NOT NULL REFERENCES players(id),
  animal_id INTEGER NOT NULL,
  look TEXT NOT NULL,
  PRIMARY KEY (week, player_id)
) STRICT;
CREATE TABLE IF NOT EXISTS show_votes (
  week INTEGER NOT NULL,
  owner INTEGER NOT NULL REFERENCES players(id),
  giver INTEGER NOT NULL REFERENCES players(id),
  at INTEGER NOT NULL,
  PRIMARY KEY (week, owner, giver)
) STRICT;
CREATE INDEX IF NOT EXISTS show_votes_by_giver ON show_votes (giver, at);`;

/** The weekly Animal Show in town. Everyone may enter one animal and vote for those of others. Ranks counts the votes and gives the cups. */
export class Show {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.enter_show = (id, p) => this.enter(id, p);
    game.moreActions.vote_show = (id, p) => this.vote(id, p);
    game.beforeDelete.push((id) => {
      game.db.prepare('DELETE FROM show_entries WHERE player_id = ?').run(id);
      game.db.prepare('DELETE FROM show_votes WHERE owner = ?1 OR giver = ?1').run(id);
    });
  }

  /** Another animal takes the place of the first one, and starts without votes. */
  private enter(playerId: number, p: Params) {
    const animal = this.game.state(playerId).animals.find((a) => a.id === p.animalId);
    if (!animal) throw new GameError(400, 'unknown_animal');
    if (Number(animal.grownAt) > this.game.now()) throw new GameError(409, 'too_young_for_show');
    if (animal.sickUntil) throw new GameError(409, 'too_ill_for_show');
    const { db } = this.game;
    const week = this.game.ranks.week();
    const had = db.prepare('SELECT animal_id FROM show_entries WHERE week = ? AND player_id = ?').get(week, playerId);
    if (had && Number(had.animal_id) === animal.id) throw new GameError(409, 'already_in_show');
    const kind = String(animal.kind);
    const look: Look = { kind, fur: String(animal.fur), ...(kind === 'horse' ? { coat: String(animal.coat), cloth: Number(animal.cloth) } : {}) };
    db.prepare('DELETE FROM show_votes WHERE week = ? AND owner = ?').run(week, playerId);
    db.prepare('INSERT OR REPLACE INTO show_entries (week, player_id, animal_id, look) VALUES (?, ?, ?, ?)').run(week, playerId, Number(animal.id), JSON.stringify(look));
    return { kind };
  }

  private votesLeft(playerId: number) {
    const { n } = this.game.db.prepare('SELECT count(*) AS n FROM show_votes WHERE giver = ? AND at >= ?').get(playerId, this.game.dayStart())!;
    return Math.max(0, catalog.show.votesPerDay - Number(n));
  }

  /** Like hearts: only from players past the first lessons, a few a day, and once a week for each animal. */
  private vote(playerId: number, p: Params) {
    const { db, ranks } = this.game;
    const week = ranks.week();
    const owner = ranks.playerOf(p.key);
    const entered = owner !== undefined && db.prepare('SELECT 1 FROM show_entries JOIN players ON id = player_id WHERE week = ? AND player_id = ? AND suspended_reason IS NULL').get(week, owner);
    if (!entered || ranks.hiddenFrom(playerId).has(owner)) throw new GameError(409, 'left_show');
    if (owner === playerId) throw new GameError(409, 'own_animal');
    if (!this.game.guideDone(playerId)) throw new GameError(409, 'finish_guide_first');
    if (db.prepare('SELECT 1 FROM show_votes WHERE week = ? AND owner = ? AND giver = ?').get(week, owner, playerId)) throw new GameError(409, 'already_voted');
    if (this.votesLeft(playerId) === 0) throw new GameError(409, 'no_votes_left');
    db.prepare('INSERT INTO show_votes (week, owner, giver, at) VALUES (?, ?, ?, ?)').run(week, owner, playerId, this.game.now());
    return { votesLeft: this.votesLeft(playerId) };
  }

  view(playerId: number, query: URLSearchParams) {
    const { db, ranks } = this.game;
    const week = ranks.week();
    const hidden = JSON.stringify([...ranks.hiddenFrom(playerId), playerId]);
    const others = 'FROM show_entries e JOIN players p ON p.id = e.player_id WHERE week = ?1 AND p.suspended_reason IS NULL AND p.id NOT IN (SELECT value FROM json_each(?2))';
    const total = Number(db.prepare(`SELECT count(*) AS n ${others}`).get(week, hidden)!.n);
    const { perPage, votesPerDay, prizes } = catalog.show;
    const pages = Math.max(1, Math.ceil(total / perPage));
    const wanted = Number(query.get('page') ?? 0);
    const page = Number.isInteger(wanted) && wanted >= 0 ? wanted % pages : 0;
    // The list starts at another place for each player, so everyone's animal is seen first by someone. It never says who is ahead.
    const entries = db
      .prepare(`SELECT p.id, p.name, look, EXISTS (SELECT 1 FROM show_votes v WHERE v.week = ?1 AND v.owner = p.id AND v.giver = ?3) AS voted
        ${others} ORDER BY (p.id * 7919 + ?3 * 104729 + ?1 * 611953) % 1000003, p.id LIMIT ?4 OFFSET ?5`)
      .all(week, hidden, playerId, perPage, page * perPage)
      .map((r) => ({ key: ranks.key(Number(r.id)), name: String(r.name), voted: r.voted === 1, ...(JSON.parse(String(r.look)) as Look) }));
    const mine = db.prepare('SELECT animal_id, look, (SELECT count(*) FROM show_votes v WHERE v.week = e.week AND v.owner = e.player_id) AS votes FROM show_entries e WHERE week = ? AND player_id = ?').get(week, playerId);
    return {
      endsAt: ranks.endsAt(),
      votesLeft: this.votesLeft(playerId),
      votesPerDay,
      prizes,
      page,
      pages,
      entries,
      mine: mine ? { animalId: Number(mine.animal_id), votes: Number(mine.votes), ...(JSON.parse(String(mine.look)) as Look) } : null,
      champions: this.champions(playerId, week - 1),
    };
  }

  /** Who stands on the stage: the best three of last week. */
  private champions(playerId: number, week: number) {
    const hidden = this.game.ranks.hiddenFrom(playerId);
    return this.game.db
      .prepare(`SELECT t.place, p.id, p.name, e.look FROM trophies t JOIN players p ON p.id = t.player_id JOIN show_entries e ON e.week = t.week AND e.player_id = t.player_id
        WHERE t.board = 'show' AND t.week = ? AND p.suspended_reason IS NULL ORDER BY t.place`)
      .all(week)
      .filter((r) => !hidden.has(Number(r.id)))
      .map((r) => ({ place: Number(r.place), name: String(r.name), ...(JSON.parse(String(r.look)) as Look) }));
  }

  /** Call inside a transaction, after the cups of the weeks before `week` were given. */
  tidy(week: number) {
    this.game.db.prepare('DELETE FROM show_votes WHERE week < ?').run(week);
    this.game.db.prepare('DELETE FROM show_entries WHERE week < ?').run(week - 1); // last week's winners are still on the stage
  }
}
