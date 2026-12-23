// Creates the admin login, or changes its password. With --if-missing it does nothing when an admin exists.
import { mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { createInterface } from 'node:readline/promises';
import { Writable } from 'node:stream';
import { Admin } from './admin.ts';
import { Game } from './game.ts';

const dataDir = process.env.DATA_DIR || join(import.meta.dirname, '..', 'data');
mkdirSync(dataDir, { recursive: true });
const game = new Game(join(dataDir, 'llama-town.db'));
const admin = new Admin(game);

if (!(process.argv.includes('--if-missing') && admin.exists())) {
  let hidden = false;
  const output = new Writable({
    write(chunk, _encoding, done) {
      if (!hidden) process.stdout.write(chunk);
      done();
    },
  });
  const ask = createInterface({ input: process.stdin, output, terminal: true });
  ask.on('SIGINT', () => process.exit(1));
  const secret = async (question: string) => {
    process.stdout.write(question);
    hidden = true;
    const answer = await ask.question('');
    hidden = false;
    process.stdout.write('\n');
    return answer;
  };
  console.log('Set up the Llama Town admin login.\n');
  for (;;) {
    const email = await ask.question('Admin email: ');
    const password = await secret('New password, at least 10 characters (typing stays hidden): ');
    if ((await secret('Same password again: ')) !== password) {
      console.log('The passwords are different. Try again.\n');
      continue;
    }
    try {
      admin.setPassword(email, password);
      break;
    } catch (e) {
      const why: Record<string, string> = { bad_email: 'That is not an email address.', short_password: 'Use at least 10 characters.' };
      console.log(`${why[(e as Error).message] ?? e} Try again.\n`);
    }
  }
  ask.close();
  console.log('Admin login saved.');
}
game.close();
