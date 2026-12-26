import { Limiter } from './limiter.ts';

/** Keep in step with ChatBox.MOST in client/scripts/chat_box.gd. */
export const MOST_LETTERS = 60;
const EVERY_MS = 1500;
const PER_MINUTE = 12;
const SAME_MS = 30_000;

/** Words that nobody has to read. The first list is also bad inside a longer word that begins with it. */
const BEGINS = ['fuck', 'motherfuck', 'shit', 'bullshit', 'bitch', 'cunt', 'faggot', 'whore', 'slut', 'porn', 'rapist', 'asshole', 'putangina', 'putanginamo', 'tangina', 'taena', 'tarantado', 'kantot', 'kantut', 'iyot', 'hindot', 'jakol', 'pokpok', 'pakshet', 'pekpek', 'burat', 'kupal', 'gagong', 'putang', 'punyeta'];
const WHOLE = ['cock', 'dick', 'pussy', 'penis', 'vagina', 'sex', 'sexy', 'rape', 'puta', 'gago', 'gaga', 'ulol', 'titi', 'puke', 'bobo', 'inutil', 'kys'];
const LOOKALIKES: Record<string, string> = { 0: 'o', 1: 'i', 3: 'e', 4: 'a', 5: 's', 7: 't', '@': 'a', $: 's', '!': 'i' };
const short = (word: string) => word.replace(/(.)\1+/g, '$1');
const begins = BEGINS.map(short);
const whole = new Set(WHOLE.map(short));

function isBad(word: string) {
  const plain = short(word.toLowerCase().replace(/[013457@$!]/g, (c) => LOOKALIKES[c]!).normalize('NFD').replace(/[^a-z]/g, ''));
  return /^n[i1]+g{2,}(er|a)/i.test(word) || whole.has(plain) || begins.some((b) => plain.startsWith(b));
}

/** One line of plain text without bad words, links, email addresses or phone numbers. Empty when nothing is left. */
export function clean(text: string): string {
  const plain = text
    .normalize('NFC')
    .replace(/\s+/g, ' ')
    // No emoji, which the game cannot draw, no invisible letters, and no towers of accents.
    .replace(/[\p{Extended_Pictographic}\p{Regional_Indicator}\p{Emoji_Modifier}\p{C}\u20e3\ufe0f]/gu, '')
    .replace(/(\p{M})\p{M}+/gu, '$1')
    .trim();
  const short60 = [...plain].slice(0, MOST_LETTERS).join('').trim();
  return short60
    .replace(/\S*(?:https?:|www\.|\S@\S|\.(?:com|net|org|ph|io|gg|me|ly|link|xyz|info|app|site|online|shop)\b)\S*/gi, '***')
    .replace(/\+?\d(?:[ ().+-]*\d){6,}/g, '***')
    .split(' ')
    .map((word) => (isBad(word) ? '***' : word))
    .join(' ');
}

/** Slows down players who write too much. Forgotten when the server restarts. */
export class Manners {
  private now: () => number;
  private minute: Limiter;
  private last = new Map<number, { text: string; at: number }>();

  constructor(now: () => number) {
    this.now = now;
    this.minute = new Limiter(PER_MINUTE, 60_000, now);
  }

  /** Why this may not be said now, or null. */
  refuses(playerId: number, text: string): 'slow' | 'same' | null {
    const last = this.last.get(playerId);
    const since = last ? this.now() - last.at : Infinity;
    if (since < EVERY_MS || this.minute.blocked(String(playerId))) return 'slow';
    return last?.text === text.toLowerCase() && since < SAME_MS ? 'same' : null;
  }

  said(playerId: number, text: string) {
    if (this.last.size > 5000) for (const [id, { at }] of this.last) if (this.now() - at > SAME_MS) this.last.delete(id);
    this.last.set(playerId, { text: text.toLowerCase(), at: this.now() });
    this.minute.add(String(playerId));
  }
}
