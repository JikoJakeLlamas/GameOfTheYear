import { catalog, type Game, GameError } from './game.ts';

export type HealthCatalog = {
  checkup: number; // energy from the free check-up, once a day
  vitamins: string; // an item
  boostMinutes: number; // farm work uses no energy for this long
  tips: string[]; // a new one every day
};

export const HEALTH_SCHEMA = `
CREATE TABLE IF NOT EXISTS health (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  checkup_at INTEGER NOT NULL DEFAULT 0,
  boost_until INTEGER NOT NULL DEFAULT 0
) STRICT;`;

/** The Hospital. Players never get ill: it only gives energy. */
export class Health {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
    game.moreActions.checkup = (id) => this.checkup(id);
    game.moreActions.take_vitamins = (id) => this.takeVitamins(id);
  }

  /** checkupAt: when the next check-up is free. */
  view(playerId: number) {
    const row = this.game.db.prepare('SELECT checkup_at, boost_until FROM health WHERE player_id = ?').get(playerId);
    const today = this.game.dayStart();
    return { checkupAt: Number(row?.checkup_at ?? 0) >= today ? today + 86_400_000 : 0, boostUntil: Number(row?.boost_until ?? 0) };
  }

  boosted(playerId: number) {
    return this.view(playerId).boostUntil > this.game.now();
  }

  private save(playerId: number, column: 'checkup_at' | 'boost_until', value: number) {
    this.game.db.prepare(`INSERT INTO health (player_id, ${column}) VALUES (?1, ?2) ON CONFLICT DO UPDATE SET ${column} = ?2`).run(playerId, value);
  }

  private checkup(playerId: number) {
    if (this.view(playerId).checkupAt) throw new GameError(409, 'checked_today');
    const energy = this.game.eat(playerId, catalog.health.checkup);
    this.save(playerId, 'checkup_at', this.game.now());
    return { energy };
  }

  private takeVitamins(playerId: number) {
    if (this.boosted(playerId)) throw new GameError(409, 'still_strong');
    this.game.takeItem(playerId, catalog.health.vitamins, 1);
    this.save(playerId, 'boost_until', this.game.now() + catalog.health.boostMinutes * 60_000);
    return {};
  }
}
