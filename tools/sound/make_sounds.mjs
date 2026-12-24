// Makes every sound and song of the game from numbers alone, so nothing needs a license.
// Run from the project root: node tools/sound/make_sounds.mjs   Then open or import the Godot project.
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';

const RATE = 22050;
const OUT = join(import.meta.dirname, '../../client/sound');
const TAU = Math.PI * 2;

// The same noise every time, so the files only change when this script does.
let seed = 1;
const random = () => {
  seed = (seed * 48271) % 2147483647;
  return seed / 2147483647;
};
const noise = () => random() * 2 - 1;
const mix = (a, b, t) => a + (b - a) * t;
const clamp = (x) => Math.min(1, Math.max(0, x));
const smooth = (t) => clamp(t) ** 2 * (3 - 2 * clamp(t));

/** Goes through [time, value] points in straight lines. */
const curve = (points) => (t) => {
  for (let i = 1; i < points.length; i++) {
    const [[t0, v0], [t1, v1]] = [points[i - 1], points[i]];
    if (t <= t1) return mix(v0, v1, clamp((t - t0) / (t1 - t0)));
  }
  return points.at(-1)[1];
};
const make = (seconds, fn) => Float32Array.from({ length: Math.round(seconds * RATE) }, (_, i) => fn(i / RATE, i));
const add = (into, sound, at, gain = 1) => {
  const from = Math.round(at * RATE);
  for (let i = 0; i < sound.length && from + i < into.length; i++) into[from + i] += sound[i] * gain;
};
const lowpass = (x, cutoff) => {
  let y = 0;
  return x.map((v, i) => (y += (1 - Math.exp((-TAU * (typeof cutoff === 'function' ? cutoff(i / RATE) : cutoff)) / RATE)) * (v - y)));
};
const highpass = (x, cutoff) => {
  const low = lowpass(x, cutoff);
  return x.map((v, i) => v - low[i]);
};
/** A clean ring that fades. */
const bell = (hz, seconds, partials = [[1, 1], [4, 0.25], [9.2, 0.08]]) =>
  make(seconds, (t) => partials.reduce((sum, [n, gain]) => (hz * n > RATE * 0.45 ? sum : sum + gain * Math.sin(TAU * hz * n * t) * Math.exp((-t * (3 + n * 1.4)) / seconds)), 0) * smooth(t / 0.004) * smooth((seconds - t) / 0.03));

/** A throat: a buzzing pitch shaped by two resonances, like a vowel. */
function voice(seconds, { pitch, first, second, loud, breath = 0.03, rough = 0 }) {
  let phase = 0;
  const air = lowpass(make(seconds, noise), 2500);
  return make(seconds, (t, i) => {
    const hz = pitch(t) * (1 + rough * Math.sin(TAU * 31 * t) + 0.008 * Math.sin(TAU * 5.5 * t));
    phase += hz / RATE;
    let v = 0;
    for (let n = 1; n * hz < 5000; n++) {
      const f = n * hz;
      const peak = (center, width) => 1 / (1 + ((f - center) / width) ** 2);
      v += (Math.sin(TAU * n * phase) / n ** 0.6) * (peak(first(t), 90) + 0.55 * peak(second(t), 140) + 0.05);
    }
    return (v + air[i] * breath * 8) * loud(t);
  });
}

/** Fades the end into the start, so the loop has no seam. */
function loop(sound, fade) {
  const n = Math.round(fade * RATE);
  const out = sound.slice(0, sound.length - n);
  for (let i = 0; i < n; i++) out[i] = sound[i] * Math.sqrt(i / n) + sound[out.length + i] * Math.sqrt(1 - i / n);
  return out;
}

function save(name, sound, peak = 0.6) {
  const top = sound.reduce((m, v) => Math.max(m, Math.abs(v)), 1e-9);
  const file = Buffer.alloc(44 + sound.length * 2);
  file.write('RIFF', 0);
  file.writeUInt32LE(36 + sound.length * 2, 4);
  file.write('WAVEfmt ', 8);
  file.writeUInt32LE(16, 16);
  file.writeUInt16LE(1, 20);
  file.writeUInt16LE(1, 22);
  file.writeUInt32LE(RATE, 24);
  file.writeUInt32LE(RATE * 2, 28);
  file.writeUInt16LE(2, 32);
  file.writeUInt16LE(16, 34);
  file.write('data', 36);
  file.writeUInt32LE(sound.length * 2, 40);
  for (let i = 0; i < sound.length; i++) file.writeInt16LE(Math.round((sound[i] / top) * peak * 32767), 44 + i * 2);
  writeFileSync(join(OUT, `${name}.wav`), file);
}

// --- Things players do ---

save('tap', make(0.05, (t) => Math.sin(TAU * mix(900, 500, t / 0.05) * t) * Math.exp(-t * 90)), 0.35);
save('pop', make(0.12, (t) => Math.sin(TAU * (380 * t + 2600 * t * t)) * Math.exp(-t * 28) * smooth(t / 0.003)), 0.5);

const dig = (at, gain) => ({ at, gain, sound: lowpass(make(0.16, (t) => noise() * Math.exp(-t * 32)), 900) });
const plant = make(0.34, () => 0);
for (const { at, gain, sound } of [dig(0, 1), dig(0.15, 0.7)]) add(plant, sound, at, gain);
save('plant', plant, 0.5);

const harvest = make(0.42, () => 0);
add(harvest, highpass(make(0.2, (t) => noise() * Math.exp(-t * 20) * (0.6 + 0.4 * Math.sin(TAU * 38 * t))), 1500), 0, 0.5);
add(harvest, make(0.12, (t) => Math.sin(TAU * (300 * t + 2200 * t * t)) * Math.exp(-t * 26)), 0.11, 0.9);
save('harvest', harvest, 0.55);

const coin = make(0.5, () => 0);
add(coin, bell(1319, 0.2), 0, 0.7);
add(coin, bell(1976, 0.42), 0.075, 1);
save('coin', coin, 0.42);

const munch = make(0.62, () => 0);
for (const [at, gain] of [[0, 1], [0.2, 0.8], [0.4, 0.65]])
  add(munch, lowpass(highpass(make(0.13, (t) => noise() * (random() > 0.55 ? 1 : 0.15) * Math.exp(-t * 26)), 500), 3200), at, gain);
save('munch', munch, 0.5);

const craft = make(0.62, () => 0);
for (const [at, gain] of [[0, 0.8], [0.22, 1]]) {
  add(craft, lowpass(make(0.08, (t) => noise() * Math.exp(-t * 60)), 2400), at, gain);
  add(craft, bell(420, 0.18, [[1, 1], [2.7, 0.5], [5.1, 0.2]]), at, gain * 0.8);
}
save('craft', craft, 0.5);

const splash = make(0.75, () => 0);
add(splash, lowpass(highpass(make(0.6, (t) => noise() * smooth(t / 0.02) * Math.exp(-t * 9)), 500), (t) => mix(5000, 900, clamp(t / 0.5))), 0);
for (const [at, hz] of [[0.16, 520], [0.27, 700], [0.42, 610]]) add(splash, make(0.09, (t) => Math.sin(TAU * (hz * t + 3000 * t * t)) * Math.exp(-t * 36)), at, 0.35);
save('splash', splash, 0.5);

const bite = make(0.36, () => 0);
for (const at of [0, 0.14]) add(bite, make(0.16, (t) => Math.sin(TAU * (420 * t + 3400 * t * t)) * Math.exp(-t * 22) * smooth(t / 0.004)), at);
save('bite', bite, 0.65);

const fanfare = make(1.3, () => 0);
[[0, 659], [0.11, 784], [0.22, 988], [0.36, 1319]].forEach(([at, hz], i) => add(fanfare, bell(hz, i === 3 ? 0.9 : 0.35), at));
save('fanfare', fanfare, 0.5);

const chime = make(0.8, () => 0);
add(chime, bell(880, 0.5), 0);
add(chime, bell(1175, 0.6), 0.14);
save('chime', chime, 0.42);

const oops = make(0.36, () => 0);
for (const [at, hz] of [[0, 330], [0.13, 262]]) add(oops, make(0.2, (t) => (Math.sin(TAU * hz * t) + 0.3 * Math.sin(TAU * hz * 2 * t)) * Math.exp(-t * 14) * smooth(t / 0.005)), at);
save('oops', oops, 0.4);

// --- Animals ---

const moo = (long, from) => {
  const open = curve([[0, 0], [long * 0.28, 1], [long * 0.65, 0.9], [long, 0.1]]);
  return voice(long, {
    pitch: curve([[0, from * 0.92], [long * 0.3, from * 1.25], [long * 0.6, from * 1.18], [long, from * 0.78]]),
    first: (t) => mix(260, 520, open(t)),
    second: (t) => mix(700, 980, open(t)),
    loud: curve([[0, 0], [0.12, 0.55], [long * 0.35, 1], [long * 0.75, 0.8], [long, 0]]),
    rough: 0.012,
  });
};
save('moo_1', moo(1.5, 118), 0.6);
save('moo_2', moo(1.05, 132), 0.6);

const hum = (long, points) =>
  voice(long, {
    pitch: curve(points),
    first: () => 330,
    second: () => 1050,
    loud: curve([[0, 0], [0.09, 0.8], [long * 0.6, 1], [long, 0]]),
    breath: 0.05,
  });
save('hum_1', hum(0.95, [[0, 205], [0.35, 262], [0.95, 214]]), 0.5);
save('hum_2', hum(0.7, [[0, 228], [0.45, 250], [0.7, 312]]), 0.5);

const bok = (long, from, to) =>
  voice(long, {
    pitch: curve([[0, from], [long * 0.3, from * 1.15], [long, to]]),
    first: () => 950,
    second: () => 1900,
    loud: curve([[0, 0], [0.012, 1], [long * 0.55, 0.6], [long, 0]]),
    breath: 0.12,
    rough: 0.05,
  });
const cluck_1 = make(0.95, () => 0);
for (const [at, gain] of [[0, 0.6], [0.2, 0.7], [0.37, 0.75]]) add(cluck_1, bok(0.085, 430, 330), at, gain);
add(cluck_1, bok(0.34, 480, 620), 0.55, 1);
save('cluck_1', cluck_1, 0.45);
const cluck_2 = make(0.62, () => 0);
for (const [at, gain] of [[0, 1], [0.24, 0.7], [0.43, 0.85]]) add(cluck_2, bok(0.1, 400, 300), at, gain);
save('cluck_2', cluck_2, 0.42);

const sweep = (seconds, points) => {
  let phase = 0;
  const hz = curve(points);
  return make(seconds, (t) => Math.sin(TAU * (phase += hz(t) / RATE)) * Math.sin(Math.PI * clamp(t / seconds)));
};
const peep = make(0.5, () => 0);
for (const at of [0, 0.16, 0.33]) add(peep, sweep(0.09, [[0, 3000], [0.04, 4100], [0.09, 3300]]), at);
save('peep', peep, 0.3);

const bird_1 = make(1.1, () => 0);
for (const [at, a, b] of [[0, 3100, 4200], [0.17, 4300, 3300], [0.42, 3100, 4200], [0.59, 4300, 3300], [0.8, 3700, 3650]]) add(bird_1, sweep(0.14, [[0, a], [0.14, b]]), at);
save('bird_1', bird_1, 0.3);
const bird_2 = make(0.95, () => 0);
for (let i = 0; i < 7; i++) add(bird_2, sweep(0.07, [[0, 4700 - i * 130], [0.07, 3700 - i * 110]]), i * 0.115, 1 - i * 0.08);
save('bird_2', bird_2, 0.28);

// --- Animals that came later ---

const seedBefore = seed;

const honk = (long, from, to) =>
  voice(long, {
    pitch: curve([[0, from * 0.9], [long * 0.2, from], [long, to]]),
    first: curve([[0, 700], [long * 0.3, 1150], [long, 800]]),
    second: () => 2300,
    loud: curve([[0, 0], [0.015, 1], [long * 0.6, 0.75], [long, 0]]),
    breath: 0.1,
    rough: 0.09,
  });
const quack_1 = make(0.75, () => 0);
for (const [at, long, gain] of [[0, 0.21, 1], [0.27, 0.17, 0.8], [0.5, 0.15, 0.6]]) add(quack_1, honk(long, 255, 190), at, gain);
save('quack_1', quack_1, 0.42);
const quack_2 = make(0.5, () => 0);
for (const [at, long, gain] of [[0, 0.13, 0.7], [0.19, 0.26, 1]]) add(quack_2, honk(long, 235, 178), at, gain);
save('quack_2', quack_2, 0.42);

const bleat = (long, from) => {
  const cry = voice(long, {
    pitch: (t) => curve([[0, from * 0.94], [long * 0.25, from * 1.08], [long, from * 0.88]])(t) * (1 + 0.035 * Math.sin(TAU * 8.5 * t)),
    first: () => 780,
    second: () => 1650,
    loud: curve([[0, 0], [0.05, 0.9], [long * 0.7, 0.8], [long, 0]]),
    breath: 0.06,
    rough: 0.03,
  });
  return cry.map((v, i) => v * (0.66 + 0.34 * Math.sin((TAU * 8.5 * i) / RATE)));  // the shaking of a goat's voice
};
save('bleat_1', bleat(0.95, 330), 0.45);
save('bleat_2', bleat(0.65, 365), 0.45);

const grunt = (long, from) =>
  voice(long, {
    pitch: curve([[0, from], [long * 0.4, from * 1.3], [long, from * 0.8]]),
    first: curve([[0, 380], [long * 0.5, 620], [long, 400]]),
    second: () => 1250,
    loud: curve([[0, 0], [0.02, 1], [long * 0.5, 0.8], [long, 0]]),
    breath: 0.35,
    rough: 0.22,
  });
const oink_1 = make(0.62, () => 0);
for (const [at, long, gain] of [[0, 0.2, 1], [0.3, 0.26, 0.85]]) add(oink_1, grunt(long, 128), at, gain);
save('oink_1', oink_1, 0.5);
const oink_2 = make(0.7, () => 0);
for (const [at, long, gain] of [[0, 0.12, 0.7], [0.19, 0.12, 0.8], [0.38, 0.28, 1]]) add(oink_2, grunt(long, 112), at, gain);
save('oink_2', oink_2, 0.5);

const woof = (long, from) =>
  voice(long, {
    pitch: curve([[0, from * 0.8], [long * 0.25, from * 1.25], [long, from * 0.6]]),
    first: curve([[0, 450], [long * 0.35, 880], [long, 480]]),
    second: () => 1450,
    loud: curve([[0, 0], [0.012, 1], [long * 0.45, 0.8], [long, 0]]),
    breath: 0.22,
    rough: 0.12,
  });
const bark_1 = make(0.62, () => 0);
for (const [at, long, gain] of [[0, 0.17, 1], [0.32, 0.2, 0.95]]) add(bark_1, woof(long, 330), at, gain);
save('bark_1', bark_1, 0.45);
save('bark_2', woof(0.22, 300), 0.45);

const mew = (long, from) =>
  voice(long, {
    pitch: curve([[0, from * 0.82], [long * 0.3, from * 1.12], [long * 0.65, from], [long, from * 0.7]]),
    first: curve([[0, 420], [long * 0.4, 980], [long, 520]]),
    second: curve([[0, 2300], [long * 0.4, 1750], [long, 1150]]),
    loud: curve([[0, 0], [0.06, 0.7], [long * 0.4, 1], [long, 0]]),
    breath: 0.05,
  });
save('meow_1', mew(0.75, 610), 0.38);
save('meow_2', mew(0.45, 690), 0.36);

seed = seedBefore; // so the sounds below stay the same

// --- Weather and water ---

const drops = make(5, noise);
const patter = make(5, () => (random() > 0.9965 ? noise() * 9 : 0));
const rain = lowpass(highpass(drops, 700), 5200).map((v, i) => v + lowpassed(patter)[i]);
function lowpassed(x) {
  return (x.soft ??= lowpass(x, 3000));
}
save('rain', loop(rain, 1), 0.5);

const wave = lowpass(make(6, noise), (t) => 620 + 260 * Math.sin((TAU * t) / 2.5) + 140 * Math.sin((TAU * t * 3) / 5));
const water = make(6, (t, i) => wave[i]);
for (let i = 0; i < 26; i++) add(water, make(0.07, (t) => Math.sin(TAU * ((500 + 60 * (i % 9)) * t + 2500 * t * t)) * Math.exp(-t * 45)), 0.1 + i * 0.22 + random() * 0.08, 0.1);
save('water', loop(water, 1), 0.4);

// Rises and falls twice before it repeats.
const gusts = (t) => 0.55 + 0.3 * Math.sin((TAU * t) / 3.5) + 0.15 * Math.sin((TAU * t) / 7 + 1);
const breeze = lowpass(lowpass(make(8, noise), (t) => 260 + 420 * gusts(t)), (t) => 420 + 500 * gusts(t));
save('wind', loop(make(8, (t, i) => breeze[i] * gusts(t)), 1), 0.45);

const crickets = make(4, (t) => {
  const chirp = (start, hz) => {
    const at = (t + start) % 1;
    return at < 0.42 ? Math.sin(TAU * hz * t) * Math.sin(Math.PI * (at / 0.42)) * Math.max(0, Math.sin(TAU * 24 * at)) ** 2 : 0;
  };
  return chirp(0, 4200) + 0.5 * chirp(0.55, 4560);
});
save('crickets', crickets, 0.3);

const rumble = lowpass(lowpass(make(3.4, noise), 170), 260);
save('thunder', make(3.4, (t, i) => rumble[i] * curve([[0, 0], [0.12, 1], [0.5, 0.55], [0.8, 0.85], [1.6, 0.4], [3.4, 0]])(t)), 0.7);

// --- Songs ---

const NOTES = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const hz = (name) => {
  const [, letter, flat, octave] = /^([A-G])(b?)(\d)$/.exec(name);
  return 440 * 2 ** ((NOTES[letter] - (flat ? 1 : 0) + (Number(octave) + 1) * 12 - 69) / 12);
};
const kept = new Map();
const once = (key, fn) => kept.get(key) ?? kept.set(key, fn()).get(key);
const wood = (f, seconds) => once(`w${f}${seconds}`, () => bell(f, seconds, [[1, 1], [3.93, 0.16], [2, 0.12]]));
/** A plucked string. */
const string = (f, seconds) =>
  once(`s${f}${seconds}`, () => {
    const period = RATE / f - 0.5;
    const line = lowpass(make((Math.ceil(period) + 2) / RATE, noise), 2600);
    const out = new Float32Array(Math.round(seconds * RATE));
    for (let i = 0; i < out.length; i++) {
      if (i < line.length) out[i] = line[i];
      else {
        const back = i - period;
        const k = Math.floor(back);
        const a = mix(out[k], out[k + 1], back - k);
        const b = mix(out[k - 1] ?? 0, out[k], back - k);
        out[i] = 0.4985 * (a + b);
      }
    }
    return out.map((v, i) => v * smooth((out.length - i) / (0.05 * RATE)));
  });
const pad = (f, seconds) => make(seconds, (t) => (Math.sin(TAU * f * t) + 0.35 * Math.sin(TAU * f * 2.003 * t) + 0.5 * Math.sin(TAU * f * 1.002 * t)) * Math.sin((Math.PI * t) / seconds) ** 0.6);

/** Bars hold eight half beats. What still rings at the end is laid over the start, so the song loops cleanly. */
function song(name, tempo, bars, accompany) {
  const half = 30 / tempo;
  const length = bars.length * 8 * half;
  const all = new Float32Array(Math.round((length + 4) * RATE));
  bars.forEach(([chords, melody], bar) => {
    const at = bar * 8 * half;
    melody.split(' ').forEach((note, i) => note !== '.' && add(all, wood(hz(note), 1.4), at + i * half + random() * 0.006, 0.5 - (i % 2) * 0.08));
    accompany(all, chords.split(' '), at, half);
  });
  const whole = Math.round(length * RATE);
  const out = all.slice(0, whole);
  for (let i = whole; i < all.length; i++) out[i - whole] += all[i];
  save(name, lowpass(out, 6000), 0.6);
}

const CHORDS = {
  C: ['C2', 'G3', 'C4', 'E4'], Am: ['A2', 'A3', 'C4', 'E4'], F: ['F2', 'A3', 'C4', 'F4'], G: ['G2', 'G3', 'B3', 'D4'],
  Dm: ['D2', 'A3', 'D4', 'F4'], Bb: ['Bb2', 'Bb3', 'D4', 'F4'], Gm: ['G2', 'Bb3', 'D4', 'G4'],
};

// Calm, for the farm.
song('farm', 92, [
  ['C', 'E5 . G5 . A5 G5 E5 .'], ['Am', 'C5 . E5 D5 C5 . A4 .'], ['F', 'A4 . C5 . F5 . E5 .'], ['G', 'D5 . . . . . G4 .'],
  ['C', 'E5 . G5 . A5 G5 E5 .'], ['Am', 'C5 . E5 . A5 . . .'], ['F G', 'A5 G5 F5 . D5 . B4 .'], ['C', 'C5 . . . . . . .'],
  ['F', 'F5 . A5 . C6 . A5 .'], ['C', 'G5 . E5 . . . . .'], ['Dm', 'F5 . D5 . A4 . D5 .'], ['G', 'G5 . . F5 E5 . D5 .'],
  ['F', 'C5 . F5 . A5 . F5 .'], ['Am', 'E5 . C5 . A4 . . .'], ['F G', 'A4 . C5 . D5 . B4 .'], ['C', 'C5 . . . . . . .'],
  ['F', '. . . . . . . .'], ['C', '. . . . G4 . C5 .'], ['F', 'A4 . . . . . . .'], ['G', '. . . . D5 . G5 .'],
], (all, chords, at, half) => {
  for (let i = 0; i < 8; i++) {
    const [bass, a, b, c] = CHORDS[chords[Math.floor((i * chords.length) / 8)]];
    if (i % 4 === 0) add(all, string(hz(bass), 2.2), at + i * half, 0.55);
    add(all, string(hz([a, b, c, b][i % 4]), 1.6), at + i * half + random() * 0.008, 0.3);
  }
  chords.forEach((name, i) => CHORDS[name].slice(1).forEach((n) => add(all, pad(hz(n), (8 * half) / chords.length + 0.6), at + (i * 8 * half) / chords.length, 0.035)));
});

// Livelier, for the town.
const shake = highpass(make(0.06, (t) => noise() * Math.exp(-t * 60)), 4000);
song('town', 112, [
  ['F', 'C5 . F5 . A5 . F5 .'], ['Bb', 'D5 . F5 . Bb5 . A5 .'], ['C', 'G5 . E5 . C5 . E5 .'], ['F', 'F5 . . . A4 . C5 .'],
  ['Dm', 'D5 . F5 . A5 . F5 .'], ['Gm', 'G5 . Bb5 . A5 . G5 .'], ['C', 'E5 . G5 . E5 . C5 .'], ['F', 'F5 . . . . . . .'],
  ['Bb', 'Bb5 . . A5 G5 . F5 .'], ['C', 'G5 . . F5 E5 . C5 .'], ['Am', 'E5 . A5 . E5 . C5 .'], ['Dm', 'D5 . F5 . D5 . A4 .'],
  ['Gm', 'Bb4 . D5 . G5 . F5 .'], ['C', 'E5 . G5 . Bb5 . G5 .'], ['F', 'A5 . F5 . C5 . F5 .'], ['C', 'E5 . . . G5 . . .'],
  ['F', '. . . . . . . .'], ['Bb', '. . . . F5 . D5 .'], ['F', 'C5 . . . . . . .'], ['C', '. . . . G4 . Bb4 .'],
], (all, [name], at, half) => {
  const [bass, ...notes] = CHORDS[name];
  for (const i of [0, 4]) add(all, string(hz(bass) * (i ? 1.5 : 1), 1.2), at + i * half, 0.6);
  for (const i of [2, 3, 6, 7]) {
    notes.forEach((n, k) => add(all, string(hz(n), 0.5), at + i * half + (i % 2 ? 2 - k : k) * 0.012, i % 2 ? 0.16 : 0.26));
    add(all, shake, at + i * half, i % 2 ? 0.04 : 0.08);
  }
});

// Jingle Bells (James Pierpont, 1857, free for everyone), for the town in December.
const bells = highpass(make(0.16, (t) => [4300, 5230, 6070, 7310].reduce((sum, f) => sum + Math.sin(TAU * f * t), 0) * Math.exp(-t * 26)), 3000);
const CHORUS = [
  ['C', 'E5 . E5 . E5 . . .'], ['C', 'E5 . E5 . E5 . . .'], ['C', 'E5 . G5 . C5 . . D5'], ['C', 'E5 . . . . . . .'],
  ['F', 'F5 . F5 . F5 . . F5'], ['C', 'F5 . E5 . E5 . E5 E5'],
];
song('christmas', 172, [
  ['C', 'G4 . E5 . D5 . C5 .'], ['C', 'G4 . . . . . G4 G4'], ['C', 'G4 . E5 . D5 . C5 .'], ['F', 'A4 . . . . . . .'],
  ['Dm', 'A4 . F5 . E5 . D5 .'], ['G', 'B4 . . . . . . .'], ['G', 'G5 . G5 . F5 . D5 .'], ['C', 'E5 . . . . . . .'],
  ['C', 'G4 . E5 . D5 . C5 .'], ['C', 'G4 . . . . . . .'], ['C', 'G4 . E5 . D5 . C5 .'], ['F', 'A4 . . . . . A4 .'],
  ['Dm', 'A4 . F5 . E5 . D5 .'], ['G', 'G5 . G5 . G5 . G5 .'], ['G', 'A5 . G5 . F5 . D5 .'], ['C', 'C5 . . . G5 . . .'],
  ...CHORUS, ['G', 'E5 . D5 . D5 . E5 .'], ['G', 'D5 . . . G5 . . .'],
  ...CHORUS, ['G', 'G5 . G5 . F5 . D5 .'], ['C', 'C5 . . . . . . .'],
], (all, [name], at, half) => {
  const [bass, ...notes] = CHORDS[name];
  for (const i of [0, 4]) add(all, string(hz(bass) * (i ? 1.5 : 1), 1), at + i * half, 0.5);
  for (const i of [2, 6]) notes.forEach((n, k) => add(all, string(hz(n), 0.5), at + i * half + k * 0.012, 0.22));
  for (const i of [0, 2, 4, 6]) add(all, bells, at + i * half, i % 4 ? 0.035 : 0.05);
});

// Last, so the noise of every sound before it stays the same.
const shutter = make(0.26, () => 0);
for (const [at, tone, gain] of [[0, 2400, 1], [0.012, 1500, 0.7], [0.11, 1900, 0.8], [0.125, 1100, 0.6]])
  add(shutter, make(0.05, (t) => (noise() * 0.6 + Math.sin(TAU * tone * t)) * Math.exp(-t * 170)), at, gain);
save('shutter', shutter, 0.4);

// The voices of the newer animals: a low, wobbling baa, a horse that neighs or blows, and a rabbit that hums.
const baa = (long, from) => {
  const cry = voice(long, {
    pitch: (t) => curve([[0, from * 0.96], [long * 0.2, from * 1.05], [long, from * 0.84]])(t) * (1 + 0.03 * Math.sin(TAU * 6.5 * t)),
    first: curve([[0, 420], [0.09, 720], [long, 680]]),
    second: () => 1380,
    loud: curve([[0, 0], [0.06, 0.8], [long * 0.65, 0.85], [long, 0]]),
    breath: 0.08,
    rough: 0.04,
  });
  return cry.map((v, i) => v * (0.72 + 0.28 * Math.sin((TAU * 6.5 * i) / RATE)));
};
save('baa_1', baa(1.05, 215), 0.45);
save('baa_2', baa(0.75, 240), 0.45);
const neigh = voice(1.5, {
  pitch: (t) => curve([[0, 520], [0.18, 980], [0.6, 820], [1.1, 520], [1.5, 300]])(t) * (1 + 0.07 * Math.sin(TAU * 11 * t)),
  first: curve([[0, 700], [0.3, 1100], [1.5, 600]]),
  second: () => 2100,
  loud: curve([[0, 0], [0.08, 0.8], [0.5, 1], [1.1, 0.6], [1.5, 0]]),
  breath: 0.12,
  rough: 0.05,
});
save('neigh', neigh.map((v, i) => v * (0.68 + 0.32 * Math.sin((TAU * 11 * i) / RATE))), 0.42);
save('snort', lowpass(make(0.7, (t) => noise() * smooth(t / 0.03) * Math.exp(-t * 5) * (0.55 + 0.45 * Math.sin(TAU * 27 * t))), 1500), 0.4);
const purr = (long, from) => voice(long, {
  pitch: curve([[0, from], [long * 0.4, from * 1.25], [long, from * 0.95]]),
  first: () => 520,
  second: () => 1900,
  loud: curve([[0, 0], [0.03, 1], [long * 0.6, 0.6], [long, 0]]),
  breath: 0.12,
});
for (const [name, pitch] of [['purr_1', 430], ['purr_2', 500]]) {
  const hums = make(0.5, () => 0);
  for (const [at, gain] of [[0, 1], [0.2, 0.8]]) add(hums, purr(0.18, pitch), at, gain);
  save(name, hums, 0.3);
}

// Hoofs on the ground, a high and a low one.
for (const [name, pitch] of [['clop_1', 620], ['clop_2', 500]]) {
  const clop = make(0.14, (t) => (Math.sin(TAU * pitch * t) * 0.8 + Math.sin(TAU * pitch * 1.83 * t) * 0.35) * Math.exp(-t * 60) * smooth(t / 0.002));
  add(clop, lowpass(make(0.1, (t) => noise() * Math.exp(-t * 55)), 1400), 0, 0.7);
  save(name, clop, 0.4);
}
