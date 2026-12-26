import { catalog, type Game } from '../src/game.ts';

/** From now on every new farm is one from before players could choose places: with a llama, a barn and all homes for animals, and crops that grow everywhere. What a test is about often comes long after the first steps. */
export function oldFarms(game: Game, homes = true) {
  if (catalog.farm.yard.w === 30) wideLand();
  game.layout.begin = (id) => {
    game.db.prepare('UPDATE players SET settled = 1, points = ? WHERE id = ?').run(game.levels.needs(catalog.animals.llama!.level!), id);
    game.layout.asBefore(id);
    game.quests.skip(id, 'plow');
    const add = game.db.prepare('INSERT INTO buildings (player_id, kind, x, y) VALUES (?, ?, ?, ?)');
    for (const [kind, { old }] of Object.entries(catalog.buildings)) if (homes && old && (kind === 'barn' || kind in catalog.animals)) add.run(id, kind, old.x, old.y);
    const tiles = Array.from({ length: 400 }, (_, i) => ({ x: i % 20, y: Math.floor(i / 20) }));
    game.layout.plow(id, tiles.filter(({ x, y }) => game.layout.isOpen(id, x, y)));
    game.db.prepare('UPDATE players SET soil_more = 300 WHERE id = ?').run(id);
  };
  return game;
}

/** The first land as it was before it became 30 by 30, with room for everything at once. Call what comes back to end it. */
export function wideLand() {
  const { land, farm, buildings } = catalog;
  const was = structuredClone({ land, farm, buildings });
  for (const l of land) Object.assign(l, { w: 69, h: 31 + 5 * land.indexOf(l) });
  Object.assign(farm, { yard: { x: -8, y: -6, w: 69, h: 31 }, gate: { x: 8, y: 21, w: 8, h: 5 } });
  for (const kind of ['market', 'mailbox', 'orders']) buildings[kind]!.start!.y++;
  return () => Object.assign(catalog, was);
}
