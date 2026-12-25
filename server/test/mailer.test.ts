import assert from 'node:assert/strict';
import { once } from 'node:events';
import { createServer, type AddressInfo } from 'node:net';
import { test } from 'node:test';
import { Accounts } from '../src/accounts.ts';
import { Game } from '../src/game.ts';
import { createMailer } from '../src/mailer.ts';

test('mail settings decide whether email login is live, a test or off', () => {
  const gmail = { GMAIL_USER: 'farm@example.com', GMAIL_APP_PASSWORD: 'abcd efgh ijkl mnop' };
  assert.equal(createMailer({}).live, false);
  assert.equal(createMailer({}).off, undefined);
  assert.equal(createMailer({ RENDER: 'true' }).off, true);
  assert.equal(createMailer({ RENDER: 'true', ...gmail }).live, true);
  assert.equal(createMailer({ RENDER: 'true', GMAIL_USER: 'farm@example.com', GMAIL_APP_PASSWORD: '' }).off, true);
  assert.throws(() => createMailer({ SMTP_URL: 'smtp://localhost' }), /MAIL_FROM/);
});

test('without mail settings online the game says so and makes no code', async () => {
  const game = new Game(':memory:');
  const accounts = new Accounts(game, createMailer({ RENDER: 'true' }), null);
  assert.equal(accounts.config().email, 'off');
  await assert.rejects(accounts.requestEmailCode('ab'.repeat(32), { email: 'a@example.com' }, '1.1.1.1'), { code: 'mail_off' });
  game.close();
});

test('a code really goes out over SMTP', async () => {
  let mail = '';
  const service = createServer((socket) => {
    let body = false;
    socket.write('220 test\r\n');
    socket.on('data', (bytes) => {
      const text = bytes.toString();
      if (body) {
        mail += text;
        if (mail.endsWith('\r\n.\r\n')) {
          body = false;
          socket.write('250 ok\r\n');
        }
      } else if (/^DATA/.test(text)) {
        body = true;
        socket.write('354 go\r\n');
      } else if (/^QUIT/.test(text)) socket.end('221 bye\r\n');
      else socket.write('250 ok\r\n');
    });
  }).listen(0, '127.0.0.1');
  await once(service, 'listening');
  const mailer = createMailer({ SMTP_URL: `smtp://127.0.0.1:${(service.address() as AddressInfo).port}`, MAIL_FROM: 'farm@example.com' });
  await mailer.check!();
  await mailer.sendCode('player@example.com', '123456');
  service.close();
  assert.match(mail, /Subject: 123456 is your Llama Town code/);
  assert.match(mail, /To: player@example.com/);
});
