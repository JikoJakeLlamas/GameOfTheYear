import { catalog, type Game } from '../src/game.ts';

/** From now on every new farm is one from before players could choose places: with a llama, a barn and all homes for animals, and crops that grow everywhere. What a test is about often comes long after the first steps. */
export function oldFarms(game: Game, homes = true) {
  game.layout.begin = (id) => {
    game.db.prepare('UPDATE players SET settled = 1, points = ? WHERE id = ?').run(game.levels.needs(catalog.animals.llama!.level!), id);
    game.layout.asBefore(id);
    const add = game.db.prepare('INSERT INTO buildings (player_id, kind, x, y) VALUES (?, ?, ?, ?)');
    for (const [kind, { old }] of Object.entries(catalog.buildings)) if (homes && old && (kind === 'barn' || kind in catalog.animals)) add.run(id, kind, old.x, old.y);
  };
  return game;
}
