import { randomBytes } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { createServer, type IncomingMessage, type ServerResponse } from 'node:http';
import { join } from 'node:path';
import { Accounts } from './accounts.ts';
import { Admin } from './admin.ts';
import type { Facebook } from './facebook.ts';
import { Friends } from './friends.ts';
import { catalog, GameError, type Game } from './game.ts';
import { createMailer, type Mailer } from './mailer.ts';
import type { Payments } from './payments.ts';
import { POLICIES } from './policies.ts';
import { Post } from './post.ts';
import { Town } from './town.ts';
import { Website } from './website.ts';

const MAX_BODY = 8 * 1024;
const BURST = 40;
const PER_SECOND = 10;
const ADMIN_PAGE = readFileSync(join(import.meta.dirname, 'admin.html'), 'utf8');

export type Services = {
  mailer?: Mailer;
  facebook?: Facebook | null;
  /** Takes real money for LlamaCash. Without it top-ups are closed. */
  payments?: Payments | null;
  /** Admin pages answer only on this PC unless this is set. Turn it on only behind HTTPS. */
  adminRemote?: boolean;
  /** Set when a reverse proxy in front adds X-Forwarded-For, so limits apply per visitor. */
  trustProxy?: boolean;
  /** A header with the visitor's address that the proxy in front always overwrites, such as cf-connecting-ip. Used instead of X-Forwarded-For. */
  ipHeader?: string;
  /** Where the game for the browser is. */
  webDir?: string;
  /** The addresses of the website, such as https://game.example. Players are only ever sent back to one of these. */
  homes?: string[];
  /** Shown on the privacy pages. */
  contact?: string;
};

async function readText(req: IncomingMessage, most: number) {
  let size = 0;
  const chunks: Buffer[] = [];
  for await (const chunk of req) {
    size += chunk.length;
    if (size > most) throw new GameError(413, 'too_large');
    chunks.push(chunk);
  }
  return Buffer.concat(chunks).toString('utf8');
}

async function readJson(req: IncomingMessage): Promise<Record<string, unknown>> {
  const text = await readText(req, MAX_BODY);
  try {
    const value = JSON.parse(text);
    if (value && typeof value === 'object' && !Array.isArray(value)) return value;
  } catch {}
  throw new GameError(400, 'bad_json');
}

function sendPage(res: ServerResponse, status: number, html: string) {
  const nonce = randomBytes(16).toString('base64');
  res
    .writeHead(status, {
      'content-type': 'text/html; charset=utf-8',
      'cache-control': 'no-store',
      'referrer-policy': 'no-referrer',
      'x-content-type-options': 'nosniff',
      'content-security-policy': `default-src 'none'; connect-src 'self'; style-src 'nonce-${nonce}'; script-src 'nonce-${nonce}'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'`,
    })
    .end(html.replaceAll('NONCE', nonce));
}

const browserPage = (title: string, body: string) => `<!DOCTYPE html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><title>Llama Town</title>
<style nonce="NONCE">body{font:20px/1.5 system-ui,sans-serif;text-align:center;padding:10vh 20px;background:#f6f1e7;color:#33271a}b{display:block;font-size:52px;letter-spacing:8px;margin:20px}</style>
<h1>${title}</h1>${body}</html>`;

const policyPage = ({ title, body }: { title: string; body: string }, contact?: string) => `<!DOCTYPE html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><title>${title} - Llama Town</title>
<style nonce="NONCE">body{font:18px/1.6 system-ui,sans-serif;max-width:680px;margin:0 auto;padding:32px 20px;background:#f6f1e7;color:#33271a}h1{line-height:1.2}h2{margin-top:32px;font-size:22px}li p{margin:8px 0}a{color:#1f6f3a}</style>
<h1>${title}</h1>${body}${contact ? `<h2>Questions</h2><p>Write to ${contact.replace(/[<>&"]/g, '')}.</p>` : ''}
<p><a href="/">Llama Town</a> | <a href="/privacy">Privacy</a> | <a href="/terms">Terms</a> | <a href="/delete-data">Delete your data</a></p></html>`;

export function createApp(game: Game, services: Services = {}) {
  const accounts = new Accounts(game, services.mailer ?? createMailer({}), services.facebook ?? null);
  game.wallet.use(services.payments ?? null);
  const admin = new Admin(game);
  const friends = new Friends(game);
  const post = new Post(game, friends);
  const town = new Town(game, friends);
  const website = new Website(services.webDir ?? join(import.meta.dirname, '..', 'web'));
  post.onGift = (id) => town.tellGift(id);
  game.barangay.onNews = (news) => town.tellField(news);
  const buckets = new Map<string, { left: number; at: number }>();

  function limit(ip: string) {
    const now = performance.now();
    if (buckets.size > 10_000) for (const [k, b] of buckets) if (now - b.at > 60_000) buckets.delete(k);
    const b = buckets.get(ip) ?? { left: BURST, at: now };
    b.left = Math.min(BURST, b.left + ((now - b.at) / 1000) * PER_SECOND);
    b.at = now;
    buckets.set(ip, b);
    if (b.left < 1) throw new GameError(429, 'slow_down');
    b.left -= 1;
  }

  function address(req: IncomingMessage) {
    const named = services.ipHeader ? req.headers[services.ipHeader.toLowerCase()] : undefined;
    if (typeof named === 'string' && named) return named;
    const forwarded = services.trustProxy ? String(req.headers['x-forwarded-for'] ?? '').split(',').at(-1)!.trim() : '';
    return forwarded || (req.socket.remoteAddress ?? '');
  }

  const bearer = (req: IncomingMessage) => /^Bearer (\S+)$/.exec(req.headers.authorization ?? '')?.[1] ?? '';

  function isThisPc(req: IncomingMessage) {
    const local = ['127.0.0.1', '::1', '::ffff:127.0.0.1'].includes(req.socket.remoteAddress ?? '');
    // The Host check stops other websites from reaching the page through DNS tricks.
    return local && !req.headers['x-forwarded-for'] && /^(localhost|127\.0\.0\.1|\[::1\])(:\d+)?$/.test(req.headers.host ?? '');
  }

  async function adminApi(req: IncomingMessage, res: ServerResponse, path: string, query: URLSearchParams): Promise<unknown> {
    const token = /(?:^|;\s*)admin=([0-9a-f]{64})/.exec(req.headers.cookie ?? '')?.[1] ?? '';
    const cookie = (value: string, age: number) =>
      res.setHeader('set-cookie', `admin=${value}; Path=/admin; HttpOnly; SameSite=Strict; Max-Age=${age}${services.adminRemote ? '; Secure' : ''}`);
    if (req.method === 'POST') {
      // Browsers cannot send JSON across sites without permission, so this blocks forged requests.
      if (!req.headers['content-type']?.startsWith('application/json')) throw new GameError(415, 'json_only');
      if (path === 'login') {
        cookie(admin.login(await readJson(req), address(req)), 12 * 3600);
        return { ok: true };
      }
      if (path === 'logout') {
        admin.logout(token);
        cookie('', 0);
        return { ok: true };
      }
    }
    const adminId = admin.authenticate(token);
    const change = /^players\/(\d{1,15})\/(suspend|restore|rename|dismiss|paid|cash)$/.exec(path);
    if (req.method === 'POST' && change) {
      const id = Number(change[1]);
      if (change[2] === 'suspend') return admin.suspend(adminId, id, await readJson(req));
      if (change[2] === 'paid') {
        const player = admin.paid(adminId, id, await readJson(req));
        town.refresh(id);
        return player;
      }
      if (change[2] === 'cash') return admin.cash(adminId, id, await readJson(req));
      return admin[change[2] as 'restore' | 'rename' | 'dismiss'](adminId, id);
    }
    if (req.method === 'GET' && path === 'overview') return { ...admin.overview(accounts.config()), inTown: town.size, payments: !services.payments ? 'off' : services.payments.test ? 'test' : 'live' };
    if (req.method === 'GET' && path === 'players') return admin.players(query);
    const id = /^players\/(\d{1,15})$/.exec(path)?.[1];
    if (req.method === 'GET' && id) return admin.player(Number(id));
    throw new GameError(404, 'not_found');
  }

  async function friendsApi(req: IncomingMessage, playerId: number, path: string): Promise<unknown> {
    const list = () => friends.list(playerId, (id) => town.has(id));
    if (req.method === 'GET' && path === '') return { ...list(), finished: game.recordQuest(playerId, 'meet') ?? [] };
    if (req.method !== 'POST') throw new GameError(404, 'not_found');
    const body = await readJson(req);
    if (path === '/add') {
      const { status, asked } = friends.addByCode(playerId, body);
      town.tellAsked(asked);
      return { status, ...list() };
    }
    if (path === '/accept') return { ...friends.accept(playerId, body), ...list() };
    if (path === '/remove') return { ...friends.remove(playerId, body), ...list() };
    if (path === '/farm') return friends.farm(playerId, body);
    throw new GameError(404, 'not_found');
  }

  async function route(req: IncomingMessage, res: ServerResponse): Promise<unknown> {
    if (req.url === '/health') return { ok: true }; // the host asks every few seconds
    const ip = address(req);
    limit(ip);
    const url = new URL(req.url ?? '/', 'http://localhost');
    const path = url.pathname;
    if (website.serve(req, res, path)) return;
    const is = (method: string, wanted: string) => req.method === method && path === wanted;

    if (path === '/admin' || path.startsWith('/admin/')) {
      if (!services.adminRemote && !isThisPc(req)) throw new GameError(404, 'not_found');
      if (is('GET', '/admin')) return sendPage(res, 200, ADMIN_PAGE);
      if (path.startsWith('/admin/api/')) return adminApi(req, res, path.slice('/admin/api/'.length), url.searchParams);
    }
    if (req.method === 'GET' && Object.hasOwn(POLICIES, path)) return sendPage(res, 200, policyPage(POLICIES[path], services.contact));
    if (is('GET', '/paid')) return sendPage(res, 200, browserPage('Thank you!', '<p>Go back to the game. If you paid, your LlamaCash arrives there in a moment.</p><p>You can close this page.</p>'));
    if (is('POST', '/payments/paymongo')) {
      await game.wallet.hear(await readText(req, 256 * 1024), String(req.headers['paymongo-signature'] ?? ''));
      return { ok: true };
    }
    if (is('GET', '/auth/facebook/callback')) {
      const state = url.searchParams.get('state') ?? '';
      const home = accounts.homeOf(state);
      // Back to the address where they began: the login key is kept there. What comes after # stays in the browser.
      const toGame = (login: string) => void res.writeHead(303, { location: `${home}/#login=${login}`, 'cache-control': 'no-store', 'referrer-policy': 'no-referrer' }).end();
      try {
        const code = await accounts.finishFacebook(state, url.searchParams.get('code') ?? '');
        if (home !== null) return toGame(code);
        return sendPage(res, 200, browserPage('Almost done', `<p>Go back to the game and type this code:</p><b>${code}</b><p>Only type it in your own game. Never send it to anyone.</p>`));
      } catch (e) {
        if (!(e instanceof GameError)) console.error('Facebook login failed:', e instanceof Error ? e.message : e);
        if (home !== null) return toGame('failed');
        return sendPage(res, 400, browserPage('Facebook login did not finish', '<p>Go back to the game and try again.</p>'));
      }
    }

    const token = bearer(req);
    if (is('GET', '/v1/catalog')) return catalog;
    if (is('GET', '/v1/auth/config')) return accounts.config();
    if (is('GET', '/v1/state')) return game.state(game.authenticate(token));
    if (is('POST', '/v1/ping')) {
      const player = game.authenticate(token);
      return { friendRequests: friends.waiting(player), gifts: game.giftsWaiting(player), helped: game.helpers.waiting(player), sold: game.bazaar.sold(player), rewards: game.barangay.waiting(player), cash: game.wallet.balance(player), weather: game.weather.forecast() };
    }
    if (is('GET', '/v1/picture')) return accounts.picture(game.authenticate(token));
    if (is('GET', '/v1/cash')) return game.wallet.view(game.authenticate(token));
    if (is('POST', '/v1/cash/topup')) return game.wallet.topUp(game.authenticate(token), await readJson(req), services.homes?.find((home) => new URL(home).host === req.headers.host) ?? services.homes?.[0] ?? `http://${req.headers.host}`);
    if (is('POST', '/v1/cash/check')) return game.wallet.check(game.authenticate(token));
    if (is('GET', '/v1/bazaar')) return game.bazaar.browse(game.authenticate(token), url.searchParams);
    if (is('GET', '/v1/barangay')) return game.barangay.field(game.authenticate(token));
    if (is('GET', '/v1/post')) return post.view(game.authenticate(token));
    if (is('GET', '/v1/ranks')) return game.ranks.view(game.authenticate(token), friends, url.searchParams);
    if (is('GET', '/v1/show')) return game.show.view(game.authenticate(token), url.searchParams);
    if (is('POST', '/v1/ranks/farm')) return game.ranks.visitRow(game.authenticate(token), friends, await readJson(req));
    if (path === '/v1/friends' || path.startsWith('/v1/friends/')) return friendsApi(req, game.authenticate(token), path.slice('/v1/friends'.length));
    if (is('POST', '/v1/register')) return game.register(token, await readJson(req));
    if (is('POST', '/v1/auth/email')) return accounts.requestEmailCode(token, await readJson(req), ip);
    if (is('POST', '/v1/auth/facebook')) return accounts.startFacebook(token, (await readJson(req)).web === true ? (services.homes?.find((home) => new URL(home).host === req.headers.host) ?? '') : null);
    if (is('POST', '/v1/auth/verify')) return accounts.verify(token, await readJson(req));
    if (is('POST', '/v1/auth/signout')) return accounts.signOut(token);
    if (is('POST', '/v1/auth/delete')) return accounts.deleteAccount(token, await readJson(req));
    const action = /^\/v1\/actions\/(\w+)$/.exec(path)?.[1];
    if (req.method === 'POST' && action) {
      const player = game.authenticate(token);
      const reply = game.act(player, action, await readJson(req));
      if (['dress', 'ride', 'groom', 'buy_vehicle', 'paint_vehicle', 'adopt_pet', 'buy_license', 'walk_pet', 'wear_title'].includes(action)) town.refresh(player);
      if (action === 'help') town.tellOwner(game.ranks.visitedBy(player));
      return reply;
    }
    throw new GameError(404, 'not_found');
  }

  const server = createServer(async (req, res) => {
    let status = 200;
    let body: unknown;
    try {
      body = await route(req, res);
      if (res.headersSent) return;
    } catch (e) {
      if (e instanceof GameError) {
        status = e.status;
        body = { error: e.code, reason: e.reason };
      } else {
        console.error(e);
        status = 500;
        body = { error: 'server_error' };
      }
    }
    if (status === 413) res.setHeader('connection', 'close');
    res.writeHead(status, { 'content-type': 'application/json', 'cache-control': 'no-store' }).end(JSON.stringify(body));
  });
  server.on('upgrade', (req, socket, head) => {
    socket.on('error', () => socket.destroy());
    try {
      limit(address(req));
      const spot = ({ '/v1/town': 'town', '/v1/town?at=barangay': 'barangay', '/v1/town?at=home': 'home', '/v1/town?at=visit': 'visit' } as const)[req.url ?? ''];
      if (!spot) throw new GameError(404, 'not_found');
      // A browser cannot add headers here, so there the token comes as the second protocol.
      town.connect(req, socket, head, bearer(req) || (/^llama, ?([0-9a-f]{64})$/.exec(req.headers['sec-websocket-protocol'] ?? '')?.[1] ?? ''), spot);
    } catch (e) {
      if (!(e instanceof GameError)) console.error(e);
      socket.end(`HTTP/1.1 ${e instanceof GameError ? e.status : 500} Refused\r\nConnection: close\r\nContent-Length: 0\r\n\r\n`);
    }
  });
  return Object.assign(server, { town });
}
