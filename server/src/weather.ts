import { catalog, hash } from './game.ts';

const DAY = 86_400_000;

export type WeatherCatalog = {
  slotMinutes: number; // the weather can change this often
  forecast: number; // how many slots players can see, with the current one
  dayMinutes: number; // real minutes in one day of the game
  week: Record<string, number>; // how many days of every week, Monday to Sunday, are rainy and so on. The others are fair
  gusts: number[]; // how often it is windy in seven days of the game, at least and at most
  share: number; // how much of such a day has its weather. The rest is fair, so no day is all rain
  fair: Record<string, number>; // what fair weather is, and how likely
  kinds: Record<string, { name: string; growth: number }>;
};

/**
 * One weather for everybody, worked out from the time alone, so nothing is stored and all players agree.
 * Future weather is known too: a crop's ripe time is settled when it is planted.
 */
export class Weather {
  private now: () => number;
  /** Tests set this to stop the weather from changing. */
  fixed: string | undefined;

  constructor(now: () => number) {
    this.now = now;
  }

  private weeks = new Map<number, string[]>(); // week -> what its days are like
  private slotMs = catalog.weather.slotMinutes * 60_000;

  kindAt(slot: number): string {
    if (this.fixed) return this.fixed;
    if (this.gustsNear(slot).has(slot)) return 'windy';
    return this.calmKindAt(slot);
  }

  private windy = new Map<number, Set<number>>(); // week of the game -> its windy slots

  /** The windy slots of the week in the game that this one begins in. They come at random, only when it would be dry, and never one right after the other. */
  private gustsNear(slot: number): Set<number> {
    const weekMs = 7 * catalog.weather.dayMinutes * 60_000;
    const week = Math.floor((slot * this.slotMs) / weekMs);
    let picked = this.windy.get(week);
    if (!picked) {
      const [least, most] = catalog.weather.gusts as [number, number];
      const count = least + Math.floor(this.chance(`gusts:${week}`) * (most - least + 1));
      const [first, after] = [week, week + 1].map((w) => Math.ceil((w * weekMs) / this.slotMs)) as [number, number];
      // The last one of a week is left out, so that the next week cannot begin with another right after it.
      const slots = Array.from({ length: after - first - 1 }, (_, i) => first + i);
      const dry = (s: number) => this.calmKindAt(s) in catalog.weather.fair;
      const order = slots.map((s) => ({ s, at: this.chance(`gust:${s}`) + (dry(s) ? 0 : 1) })).sort((a, b) => a.at - b.at);
      picked = new Set();
      for (const { s } of order) if (picked.size < count && !picked.has(s - 1) && !picked.has(s + 1)) picked.add(s);
      if (this.windy.size > 100) this.windy.clear();
      this.windy.set(week, picked);
    }
    return picked;
  }

  /** The weather without the wind. */
  private calmKindAt(slot: number): string {
    const { share, fair } = catalog.weather;
    const day = this.dayAt(slot * this.slotMs);
    if (day !== 'fair' && this.chance(`today:${slot}`) < share) return day;
    const kinds = Object.entries(fair);
    let pick = this.chance(`weather:${slot}`) * kinds.reduce((sum, [, n]) => sum + n, 0);
    for (const [kind, n] of kinds) if ((pick -= n) < 0) return kind;
    return kinds[0]![0];
  }

  /** From 0 to 1, and always the same for the same words. */
  private chance(words: string) {
    return parseInt(hash(words).slice(0, 8), 16) / 2 ** 32;
  }

  /** What kind of day this is in the Philippines: rain, storm or fair. Each week has its days in another order. */
  dayAt(at: number): string {
    // Day 0 was a Thursday, so three days earlier was a Monday.
    const day = Math.floor((at + catalog.quests.dayOffsetHours * 3_600_000) / DAY) + 3;
    const week = Math.floor(day / 7);
    let order = this.weeks.get(week);
    if (!order) {
      const days = Object.entries(catalog.weather.week).flatMap(([kind, n]) => Array<string>(n).fill(kind));
      while (days.length < 7) days.push('fair');
      order = days.map((kind, i) => ({ kind, at: this.chance(`day:${week}:${i}`) })).sort((a, b) => a.at - b.at).map((d) => d.kind);
      this.weeks.set(week, order);
    }
    return order[day - week * 7]!;
  }

  current(): string {
    return this.kindAt(Math.floor(this.now() / this.slotMs));
  }

  /** The same hours as in the client's daylight.gd. */
  isNight(): boolean {
    const hour = ((this.now() / 60_000 / catalog.weather.dayMinutes) % 1) * 24;
    return hour < 5 || hour >= 19;
  }

  forecast() {
    const first = Math.floor(this.now() / this.slotMs);
    return Array.from({ length: catalog.weather.forecast }, (_, i) => ({ kind: this.kindAt(first + i), from: (first + i) * this.slotMs }));
  }

  /** When something planted at this moment is ripe, if it takes this long in dry weather. */
  ripeAt(from: number, seconds: number): number {
    let at = from;
    let left = seconds * 1000;
    for (;;) {
      const slot = Math.floor(at / this.slotMs);
      const { growth } = catalog.weather.kinds[this.kindAt(slot)]!;
      const end = (slot + 1) * this.slotMs;
      if ((end - at) * growth >= left) return Math.round(at + left / growth);
      left -= (end - at) * growth;
      at = end;
    }
  }
}
