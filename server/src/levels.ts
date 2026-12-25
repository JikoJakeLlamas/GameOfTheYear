import { catalog, type Game } from './game.ts';

export type LevelCatalog = {
  /** Level n needs step * n * (n - 1) points. */
  step: number;
  most: number;
  /** Points for an action, whatever the amount. */
  points: Record<string, number | undefined>;
};

/** Farm work gives points, and points give levels. Some things only come with a level, such as the llama. */
export class Levels {
  private game: Game;

  constructor(game: Game) {
    this.game = game;
  }

  /** The points for a level. */
  needs(level: number) {
    return catalog.levels.step * level * (level - 1);
  }

  /** from and to: the points where this level began and where the next one begins. to is null at the last level. */
  view(playerId: number) {
    const points = Number(this.game.db.prepare('SELECT points FROM players WHERE id = ?').get(playerId)!.points);
    let level = 1;
    while (level < catalog.levels.most && points >= this.needs(level + 1)) level++;
    return { level, points, from: this.needs(level), to: level < catalog.levels.most ? this.needs(level + 1) : null };
  }

  /** Returns the new level when this was enough for one, otherwise null. */
  earn(playerId: number, action: string) {
    const points = catalog.levels.points[action];
    if (!points) return null;
    const before = this.view(playerId).level;
    this.game.db.prepare('UPDATE players SET points = points + ? WHERE id = ?').run(points, playerId);
    const { level } = this.view(playerId);
    return level > before ? level : null;
  }
}
