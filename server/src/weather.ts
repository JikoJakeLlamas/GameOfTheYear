import { catalog, hash } from './game.ts';

export type WeatherCatalog = {
  slotMinutes: number; // the weather can change this often
  forecast: number; // how many slots players can see, with the current one
  dayMinutes: number; // real minutes in one day of the game
  kinds: Record<string, { name: string; chance: number; growth: number }>;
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

  private slotMs = catalog.weather.slotMinutes * 60_000;

  kindAt(slot: number): string {
    if (this.fixed) return this.fixed;
    const kinds = Object.entries(catalog.weather.kinds);
    const total = kinds.reduce((sum, [, k]) => sum + k.chance, 0);
    let pick = (parseInt(hash(`weather:${slot}`).slice(0, 8), 16) / 2 ** 32) * total;
    for (const [kind, { chance }] of kinds) if ((pick -= chance) < 0) return kind;
    return kinds[0]![0];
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
