import { existsSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { createFacebook } from './facebook.ts';
import { Game } from './game.ts';
import { createApp } from './http.ts';
import { createMailer } from './mailer.ts';
import { createPayments } from './payments.ts';

const root = join(import.meta.dirname, '..');
if (existsSync(join(root, '.env'))) process.loadEnvFile(join(root, '.env'));
const { env } = process;

// Only this PC can connect by default. HOST=0.0.0.0 opens it to phones on the same Wi-Fi.
const host = env.HOST || '127.0.0.1';
const port = Number(env.PORT || 8787);
const dataDir = env.DATA_DIR || join(root, 'data');
mkdirSync(dataDir, { recursive: true });

const mailer = createMailer(env);
const homes = [env.PUBLIC_URL, env.RENDER_EXTERNAL_URL].filter((home) => home !== undefined && home !== '').map((home) => home!.replace(/\/$/, ''));
const facebook =
  env.FACEBOOK_APP_ID && env.FACEBOOK_APP_SECRET
    ? createFacebook({ appId: env.FACEBOOK_APP_ID, appSecret: env.FACEBOOK_APP_SECRET, publicUrl: homes[0] ?? `http://localhost:${port}` })
    : null;

// Test keys give LlamaCash for play money, so they must be asked for by name.
const paymongo = env.PAYMONGO_SECRET_KEY ?? '';
const payments =
  paymongo && env.PAYMONGO_WEBHOOK_SECRET && (!paymongo.startsWith('sk_test_') || env.PAYMONGO_TEST === '1')
    ? createPayments({ secretKey: paymongo, webhookSecret: env.PAYMONGO_WEBHOOK_SECRET, methods: env.PAYMONGO_METHODS?.split(',').map((m) => m.trim()).filter(Boolean) })
    : null;

const game = new Game(join(dataDir, 'llama-town.db'));
const app = createApp(game, { mailer, facebook, payments, adminRemote: env.ADMIN_REMOTE === '1', trustProxy: env.TRUST_PROXY === '1', ipHeader: env.CLIENT_IP_HEADER || undefined, homes, contact: env.CONTACT_EMAIL || env.GMAIL_USER || undefined });
const server = app.listen(port, host, () => {
  console.log(`Llama Town server: http://${host}:${port}`);
  console.log(`Admin page:        http://localhost:${port}/admin`);
  if (mailer.off) console.log('Email login: OFF. Set GMAIL_USER and GMAIL_APP_PASSWORD under Environment.');
  else if (!mailer.live) console.log('Email: TEST MODE. Login codes appear in this window.');
  mailer.check?.().then(
    () => console.log('Email login: ready.'),
    (e: Error) => console.error('Email login: NOT WORKING.', e.message),
  );
  console.log(payments ? (payments.test ? 'Top-ups: TEST MODE. LlamaCash is given for play money.' : 'Top-ups: ready.') : 'Top-ups: closed (no PayMongo keys, or test keys without PAYMONGO_TEST=1).');
  if (!facebook) console.log('Facebook login: off (no app ID and secret in server/.env).');
});

for (const signal of ['SIGINT', 'SIGTERM'] as const)
  process.on(signal, () => {
    server.close(() => {
      game.close();
      process.exit(0);
    });
    app.town.close();
    server.closeAllConnections();
  });
