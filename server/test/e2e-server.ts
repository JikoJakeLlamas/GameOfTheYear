// Throwaway in-memory servers for the client end-to-end test, one per scenario so their clocks are independent.
// POST /test/skip?ms=N moves a server's clock forward.
// GET /test/suspend suspends everyone. GET /test/code answers with the last emailed code. /test/fb plays the part of Facebook.
// GET /test/rich gives everyone 500 coins, /test/coins?to=30 that many, /test/points?to=199 so much for levels, /test/give?item=corn&qty=5 those, /test/pantry 10 of everything recipes need, /test/tired 20 energy. /test/graduate finishes everyone's first quests, /test/cash?add=500 gives LlamaCash, /test/saved links everyone's farm to an email, /test/pay pays all open top-ups, /test/license gives everyone the town license for dogs and two paid puppies and kittens. /test/sick makes everyone's bought animals ill, /test/bugs puts a snail on every growing crop, /test/fur?kind=cow&fur=brown+black colors everyone's first animal of a kind, /test/show fills the Animal Show and its stage, /test/album fills everyone's fish page and counts 150 caught fish. GET /test/visitor brings a second player to town, who tells what they heard on /test/heard.
// GET /test/visitor?at=home brings them to their own farm, and ?at=visit to the farm of the last player, outside with them. GET /test/visitor?at=barangay brings them to the barangay farm instead, and /test/harvested?total=499 sets what was brought in this week.
// No festival is held until /test/festival?id= starts one.
// Every farm starts as one from before players could choose places, with a barn and all homes for animals, until /test/newcomers asks for farms as real new players get them.
// The weather stays sunny until /test/weather?kind= changes it.
// GET /test/ready and /test/done answer once every test window has asked: windows that open or close move the focus,
// which cancels a click in another window.
import { readFileSync } from 'node:fs';
import { createFacebook } from '../src/facebook.ts';
import { catalog, Game } from '../src/game.ts';
import { createApp } from '../src/http.ts';
import { WebSocket } from 'ws';
import { oldFarms, wideLand } from './helpers.ts';

const realLand = process.argv.includes('real-land');
const ports = process.argv.slice(2).filter((a) => a !== 'real-land').map(Number);
// Most scenarios are about a farm with everything on it, which needs the wide land of before.
if (!realLand) wideLand();
const waiting: Record<string, { end(body: string): void }[]> = { '/test/ready': [], '/test/done': [] };
let listening = 0;
// Every run starts on the same Tuesday morning, so no test depends on the day it runs: weeks end on Mondays.
const shift = Date.UTC(2027, 2, 2, 2) - Date.now();

for (const port of ports) {
  let skipped = 0;
  let lastCode = '';
  let visitor: WebSocket | undefined;
  const heard: unknown[] = [];
  const bills = new Map<string, { pesos: number; paid: boolean }>();
  const publicUrl = `http://127.0.0.1:${port}`;
  const fake = `${publicUrl}/test/fb`;
  const game = new Game(':memory:', () => Date.now() + shift + skipped);
  const begin = game.layout.begin;
  if (!realLand) oldFarms(game);
  game.weather.fixed = 'sunny';
  game.festivals.fixed = null; // the tests must not depend on the date
  const app = createApp(game, {
    mailer: { live: true, sendCode: async (_email, code) => void (lastCode = code) },
    // Plays the payment company: /test/pay says that everything opened so far is paid.
    payments: {
      test: true,
      open: async ({ reference, pesos }) => (bills.set(reference, { pesos, paid: false }), { session: reference, url: `https://pay.test/${reference}` }),
      look: async (session) => ({ paid: bills.get(session)!.paid, pesos: bills.get(session)!.pesos, payment: `pay_${session}` }),
      message: () => null,
    },
    facebook: createFacebook({ appId: 'app', appSecret: 'secret', publicUrl, dialogBase: fake, graphBase: fake }),
  });
  const [handler] = app.listeners('request') as ((...a: unknown[]) => void)[];
  app.removeAllListeners('request');
  app.on('request', (req, res) => {
    const group = waiting[String(req.url)];
    if (group) {
      if (group.push(res) === ports.length) for (const r of group) r.end('{}');
      return;
    }
    const url = new URL(req.url ?? '/', publicUrl);
    if (url.pathname === '/test/newcomers') {
      game.layout.begin = begin;
      return res.end('{}');
    }
    if (url.pathname === '/test/suspend') {
      game.db.exec("UPDATE players SET suspended_reason = 'Testing the suspend screen'");
      return res.end('{}');
    }
    if (url.pathname === '/test/visitor') {
      const token = 'e'.repeat(64);
      game.register(token, { name: 'Kiko', avatar: { skin: '#b57a50', hair: '#2b1d17', shirt: '#4aa564' } });
      const at = url.searchParams.get('at');
      const spot = { barangay: { x: 11.5, z: 16.5 }, home: { x: 12.5, z: 18.5 }, visit: { x: 11.5, z: 14.5 } }[String(at)] ?? { x: 29.5, z: 40.5 };
      if (at === 'visit') {
        const owner = Number(game.db.prepare("SELECT max(id) AS id FROM players WHERE name = 'Tester'").get()!.id);
        game.ranks.visit(game.authenticate(token), owner, true);
      }
      const come = () => {
        visitor = new WebSocket(`ws://127.0.0.1:${port}/v1/town${at ? `?at=${at}` : ''}`, { headers: { authorization: `Bearer ${token}` } });
        visitor.on('message', (d) => heard.push(JSON.parse(String(d))));
        visitor.once('open', () => {
          if (at === 'home') visitor!.send(JSON.stringify({ t: 'out', on: true, ...spot }));
          else visitor!.send(JSON.stringify({ t: 'move', ...spot }));
          res.end('{}');
        });
      };
      // At home nobody comes in while they are still elsewhere.
      visitor?.close();
      setTimeout(come, visitor ? 200 : 0);
      return;
    }
    if (url.pathname === '/test/visitor-does') {
      visitor!.send(url.searchParams.get('message')!);
      return res.end('{}');
    }
    if (url.pathname === '/test/visitor-calls') {
      const body = url.searchParams.get('body');
      fetch(`${publicUrl}/v1/${url.searchParams.get('path')}`, { method: body ? 'POST' : 'GET', headers: { authorization: `Bearer ${'e'.repeat(64)}` }, ...(body ? { body } : {}) })
        .then((r) => r.text())
        .then((text) => res.end(text));
      return;
    }
    if (url.pathname === '/test/visitor-acts') {
      const { action, ...body } = JSON.parse(url.searchParams.get('body')!);
      game.act(game.authenticate('e'.repeat(64)), action, body);
      return res.end('{}');
    }
    if (url.pathname === '/test/heard') return res.end(JSON.stringify({ heard }));
    if (url.pathname === '/test/rich') {
      game.db.exec('UPDATE players SET coins = 500, rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/harvested') {
      game.db.prepare('INSERT INTO barangay_weeks VALUES (?, ?) ON CONFLICT DO UPDATE SET vegetables = excluded.vegetables').run(game.ranks.week(), Number(url.searchParams.get('total')));
      return res.end('{}');
    }
    if (url.pathname === '/test/coins') {
      game.db.prepare('UPDATE players SET coins = ?, rev = rev + 1').run(Number(url.searchParams.get('to')));
      return res.end('{}');
    }
    if (url.pathname === '/test/points') {
      game.db.prepare('UPDATE players SET points = ?, rev = rev + 1').run(Number(url.searchParams.get('to')));
      return res.end('{}');
    }
    if (url.pathname === '/test/give') {
      for (const p of game.db.prepare('SELECT id FROM players').all()) game.addItem(Number(p.id), url.searchParams.get('item')!, Number(url.searchParams.get('qty')));
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/pantry') {
      const put = game.db.prepare('INSERT OR REPLACE INTO inventory SELECT id, ?, 10 FROM players');
      for (const { needs } of Object.values(catalog.craft.recipes)) for (const item of Object.keys(needs)) put.run(item);
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/weather') {
      game.weather.fixed = url.searchParams.get('kind')!;
      return res.end('{}');
    }
    if (url.pathname === '/test/festival') {
      game.festivals.fixed = url.searchParams.get('id');
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/lessons') {
      // Newcomers who did all First steps before this one.
      const { guide } = catalog.quests;
      const put = game.db.prepare('INSERT OR REPLACE INTO quest_progress SELECT id, 0, ?, ?, 1 FROM players');
      for (const q of guide.slice(0, guide.findIndex((q) => q.id === url.searchParams.get('from')))) put.run(q.id, q.qty);
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/pay') {
      for (const bill of bills.values()) bill.paid = true;
      return res.end('{}');
    }
    if (url.pathname === '/test/saved') {
      for (const p of game.db.prepare('SELECT id FROM players').all()) game.db.prepare("INSERT INTO identities (provider, subject, player_id, label, created_at) VALUES ('email', ?, ?, 'tala@example.com', 0)").run(`tala${p.id}@example.com`, Number(p.id));
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/cash') {
      for (const p of game.db.prepare('SELECT id FROM players').all()) game.wallet.adjust(Number(p.id), Number(url.searchParams.get('add')));
      return res.end('{}');
    }
    if (url.pathname === '/test/license') {
      for (const p of game.db.prepare('SELECT id FROM players').all()) for (const what of ['license', 'dog', 'dog', 'cat', 'cat'] as const) game.pets.setPaid(Number(p.id), what, true);
      return res.end('{}');
    }
    if (url.pathname === '/test/graduate') {
      const put = game.db.prepare('INSERT OR REPLACE INTO quest_progress SELECT id, 0, ?, ?, 1 FROM players');
      for (const q of catalog.quests.guide) put.run(q.id, q.qty);
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/bugs') {
      game.db.prepare("UPDATE plantings SET pest = 'snail', pest_at = ? WHERE ready_at > ?").run(game.now(), game.now());
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/fur') {
      game.db.prepare('UPDATE animals SET fur = ? WHERE id IN (SELECT min(id) FROM animals WHERE kind = ? GROUP BY player_id)').run(url.searchParams.get('fur'), url.searchParams.get('kind'));
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/show-votes') {
      const owner = Number(game.db.prepare('SELECT id FROM players WHERE name = ?').get(url.searchParams.get('name'))!.id);
      const givers = game.db.prepare('SELECT id FROM players WHERE id <> ? ORDER BY id DESC LIMIT ?').all(owner, Number(url.searchParams.get('votes')));
      for (const { id } of givers) game.db.prepare('INSERT INTO show_votes (week, owner, giver, at) VALUES (?, ?, ?, ?)').run(game.ranks.week(), owner, Number(id), game.now());
      return res.end('{}');
    }
    if (url.pathname === '/test/show') {
      const week = game.ranks.week();
      const looks = [['cow', 'golden brown'], ['sheep', 'rose plain'], ['chicken', 'black golden'], ['horse', 'plain plain'], ['llama', 'plain plain'], ['pig', 'plain gray'], ['bunny', 'cream brown'], ['goat', 'brown cream'], ['duck', 'golden black'], ['cow', 'plain rose'], ['sheep', 'black cream'], ['pig', 'golden plain']];
      looks.forEach(([kind, fur], i) => {
        const token = (0xf00 + i).toString(16).padStart(64, '0');
        game.register(token, { name: ['Ana', 'Ben', 'Carlo', 'Dina', 'Elmo', 'Fe', 'Gino', 'Hana', 'Ivan', 'Joy', 'Kaloy', 'Liza'][i]!, avatar: { skin: '#b57a50', hair: '#2b1d17', shirt: '#4aa564' } });
        const id = game.authenticate(token);
        const look = JSON.stringify({ kind, fur, ...(kind === 'horse' ? { coat: 'golden', cloth: 1 } : {}) });
        for (const w of [week - 1, week]) game.db.prepare('INSERT INTO show_entries (week, player_id, animal_id, look) VALUES (?, ?, 0, ?)').run(w, id, look);
        if (i < 3) game.db.prepare("INSERT INTO trophies (player_id, week, board, place) VALUES (?, ?, 'show', ?)").run(id, week - 1, i + 1);
      });
      return res.end('{}');
    }
    if (url.pathname === '/test/album') {
      for (const p of game.db.prepare('SELECT id FROM players').all()) {
        game.album.add(Number(p.id), Object.fromEntries(Object.keys(catalog.fishing.fish).map((f) => [f, 30])));
        game.album.record(Number(p.id), 'reel', 150);
      }
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/sick') {
      for (const a of game.db.prepare("SELECT id, player_id FROM animals WHERE kind <> 'llama'").all()) game.sicken(Number(a.player_id), Number(a.id));
      game.db.exec('UPDATE players SET rev = rev + 1');
      return res.end('{}');
    }
    if (url.pathname === '/test/tired') {
      game.db.prepare('UPDATE players SET energy = 20, energy_at = ?, rev = rev + 1').run(game.now());
      return res.end('{}');
    }
    if (url.pathname === '/test/code') return res.end(JSON.stringify({ code: lastCode }));
    if (url.pathname.startsWith('/test/fb/')) {
      if (url.pathname.endsWith('/dialog/oauth'))
        return res.writeHead(302, { location: `${url.searchParams.get('redirect_uri')}?code=x&state=${url.searchParams.get('state')}` }).end();
      if (url.pathname.endsWith('/face.png')) return res.end(readFileSync(new URL('../../client/art/dog_corgi.png', import.meta.url)));
      return res.end(JSON.stringify({ access_token: 'T', id: '777', name: 'Tala Reyes', picture: { data: { url: `${fake}/face.png` } } }));
    }
    const ms = /^\/test\/skip\?ms=(\d+)$/.exec(req.url ?? '')?.[1];
    if (!ms) return handler(req, res);
    skipped += Number(ms);
    res.end('{}');
  });
  app.listen(port, '127.0.0.1', () => {
    if (++listening === ports.length) console.log('e2e servers ready');
  });
}
