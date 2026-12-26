// Runs the client end-to-end test. Usage: node test/e2e.mjs [screenshot folder] [only these scenarios, split by commas]
import { spawn, spawnSync } from 'node:child_process';
import { join } from 'node:path';

const root = join(import.meta.dirname, '..', '..');
const godot = process.env.GODOT ?? join(root, 'tools/godot/Godot_v4.8-stable_win64_console.exe');
const client = join(root, 'client');
const shots = process.argv[2];
const only = process.argv[3]?.split(',');

// A few windows at a time: six at once makes a small PC too slow for the simulated taps.
// settings, camera and town measure the top frame rate, which starves any other window.
const batches = [
  { farming: 8799, animals: 8801, crowd: 8804 },
  { account: 8802, build: 8805, friends: 8806 },
  { trees: 8807, ranks: 8809, pets: 8811, premium: 8833 },
  { pasture: 8808, house: 8810, forest: 8812 },
  { festival: 8813, helping: 8814, bazaar: 8815 },
  { photo: 8816, barangay: 8817, horses: 8818, chat: 8834, together: 8841 },
  { deliveries: 8819, homes: 8820, show: 8824 },
  { album: 8821, ranch: 8822, babies: 8823 },
  { greenhouse: 8825, guide: 8827, lessons: 8828 },
  { start: 8829, land: 8831, custom: 8832 },
  { heroes: 8840, rooms: 8835, edit: 8836 },
  { settings: 8826 },
  { benchmark: 8830 },
  { camera: 8800, town: 8803 },
]
  .map((batch) => Object.fromEntries(Object.entries(batch).filter(([scenario]) => !only || only.includes(scenario))))
  .filter((batch) => Object.keys(batch).length > 0)
  // On a PC with little memory left: E2E_WINDOWS=1 or 2.
  .flatMap((batch) => {
    const all = Object.entries(batch);
    const most = Number(process.env.E2E_WINDOWS ?? 3);
    return Array.from({ length: Math.ceil(all.length / most) }, (_, i) => Object.fromEntries(all.slice(i * most, i * most + most)));
  });
spawnSync(godot, ['--headless', '--path', client, '--import'], { stdio: 'ignore', timeout: 60_000 });
const play = ([scenario, port]) =>
  new Promise((done) => {
    const args = ['--audio-driver', 'Dummy', '--path', client, 'res://tests/e2e.tscn', '--', `--server=http://127.0.0.1:${port}`, `--session=e2e-${scenario}`, `--scenario=${scenario}`];
    if (shots) args.push(`--shots=${shots}`);
    const run = spawn(godot, args, { stdio: ['ignore', 'pipe', 'pipe'], timeout: 185_000 });
    let output = '';
    run.stdout.on('data', (chunk) => {
      output += chunk;
      process.stdout.write(chunk);
    });
    run.stderr.on('data', (chunk) => {
      output += chunk;
      process.stderr.write(chunk);
    });
    // A script error ends a scenario half-way without a failed check. A window closed early also exits with 0, so the final line must be there too.
    run.once('close', (code, signal) => {
      const passed = code === 0 && output.includes(`${scenario}: PASSED`) && !output.includes('SCRIPT ERROR');
      if (!passed) console.log(`${scenario}: did not pass (exit ${code}, signal ${signal})`);
      done(passed ? 0 : 1);
    });
  });
let failed = false;
for (const scenarios of batches) {
  const server = spawn(process.execPath, [join(import.meta.dirname, 'e2e-server.ts'), ...Object.values(scenarios).map(String), ...('start' in scenarios || 'land' in scenarios || 'custom' in scenarios ? ['real-land'] : [])], { stdio: ['ignore', 'pipe', 'inherit'] });
  const started = await new Promise((r) => {
    server.stdout.once('data', () => r(true));
    server.once('exit', () => r(false));
  });
  if (!started) process.exit(1);
  const codes = await Promise.all(Object.entries(scenarios).map(play));
  server.kill();
  failed ||= codes.some((c) => c !== 0);
}
process.exit(failed ? 1 : 0);
