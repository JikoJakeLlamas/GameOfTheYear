/** Allows `max` events per key in a sliding window. Kept in memory: a restart clears it. */
export class Limiter {
  private hits = new Map<string, number[]>();
  private max: number;
  private windowMs: number;
  private now: () => number;

  constructor(max: number, windowMs: number, now: () => number) {
    this.max = max;
    this.windowMs = windowMs;
    this.now = now;
  }

  private recent(key: string) {
    const since = this.now() - this.windowMs;
    const list = (this.hits.get(key) ?? []).filter((t) => t > since);
    if (list.length) this.hits.set(key, list);
    else this.hits.delete(key);
    return list;
  }

  blocked(key: string) {
    return this.recent(key).length >= this.max;
  }

  add(key: string) {
    if (this.hits.size > 10_000) for (const k of [...this.hits.keys()]) this.recent(k);
    this.hits.set(key, [...this.recent(key), this.now()]);
  }

  clear(key: string) {
    this.hits.delete(key);
  }
}
