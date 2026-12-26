import { createHash, randomUUID } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import catalogJson from './catalog.json' with { type: 'json' };
import { PARTY_SCHEMA, type PartyCatalog } from './parties.ts';
import { QUEST_SCHEMA, type QuestCatalog, Quests } from './quests.ts';
import { RANK_SCHEMA, Ranks } from './ranks.ts';
import { Bank, BANK_SCHEMA, type BankCatalog } from './bank.ts';
import { Barangay, BARANGAY_SCHEMA, type BarangayCatalog } from './barangay.ts';
import { Bazaar, BAZAAR_SCHEMA, type BazaarCatalog } from './bazaar.ts';
import { type HorseCatalog, Stable, STABLE_SCHEMA } from './stable.ts';
import { Garage, GARAGE_SCHEMA, type VehicleCatalog } from './garage.ts';
import { Health, HEALTH_SCHEMA, type HealthCatalog } from './health.ts';
import { Supplies, type SuppliesCatalog } from './supplies.ts';
import { type PetCatalog, Pets, PETS_SCHEMA } from './pets.ts';
import { type CashCatalog, WALLET_SCHEMA, Wallet } from './wallet.ts';
import { FESTIVAL_SCHEMA, type FestivalCatalog, Festivals } from './festivals.ts';
import { HELP_SCHEMA, type HelpCatalog, Helpers } from './helpers.ts';
import { Deliveries, DELIVERY_SCHEMA, type DeliveryCatalog } from './deliveries.ts';
import { Album, ALBUM_SCHEMA, type AlbumCatalog } from './album.ts';
import { type Building, Layout, LAYOUT_SCHEMA } from './layout.ts';
import { type LevelCatalog, Levels } from './levels.ts';
import { Ranch, RANCH_SCHEMA, type RanchCatalog } from './ranch.ts';
import { Nursery, type NurseryCatalog } from './nursery.ts';
import { Greenhouse, GREENHOUSE_SCHEMA, type GreenhouseCatalog } from './greenhouse.ts';
import { Show, SHOW_SCHEMA, type ShowCatalog } from './show.ts';
import { HOME_SCHEMA, Homes, type HomeTier } from './homes.ts';
import { type PestCatalog, Pests } from './pests.ts';
import { Forest, FOREST_SCHEMA, type ForestCatalog } from './forest.ts';
import { Workshop, WORKSHOP_SCHEMA } from './workshop.ts';
import { Room, ROOM_SCHEMA, type RoomCatalog } from './room.ts';
import { Weather, type WeatherCatalog } from './weather.ts';

type Item = { name: string; buyPrice?: number; sellPrice?: number; once?: boolean };
type Crop = { name: string; seed: string; produce: string; yield: number; growSeconds: number };
/** Trees stay: after each picking the next fruit takes regrowSeconds. */
/** Animals hatch or are born as babies. Once grown, each feeding gives one product after produceSeconds. */
type Tree = { name: string; sapling: string; produce: string; yield: number; growSeconds: number; regrowSeconds: number };
type Animal = {
  name: string;
  plural: string;
  gift?: boolean; // every player gets one for free
  level?: number; // but not before this level
  buyPrice?: number;
  max: number;
  perBarn?: number; // more places for each step of the barn
  growSeconds: number;
  feed: number;
  produce: string;
  produceSeconds: number;
};
/** Working uses energy; food and time bring it back. Without it players only walk slower, and nothing is ever refused. */
type Energy = {
  max: number;
  low: number; // below this, walking is slower by the share in slowBy
  restSeconds: number; // resting this long gives one, also while the game is closed
  slowBy: number;
  costs: Record<string, number | undefined>; // per action
  food: Record<string, number | undefined>; // items that can be eaten from the bag
  menus: Record<string, Record<string, { name: string; price: number; energy: number } | undefined>>; // eaten on the spot, by building
};
type Fishing = {
  bait: string;
  waitSeconds: number[]; // shortest and longest wait for a bite
  windowSeconds: number; // how long the player has to pull
  graceSeconds: number; // extra time for a slow connection
  fish: Record<string, { chance: number; when?: string; weather?: string[]; hint: string }>;
};
export type Rect = { x: number; y: number; w: number; h: number };
export type Catalog = {
  starter: { coins: number; items: Record<string, number> };
  helpWhenBroke: { item: string; qty: number };
  items: Record<string, Item>;
  crops: Record<string, Crop>;
  animals: Record<string, Animal>;
  /** After giving something, an animal may feel ill: two or three in a week of the game (perWeek, a day lasts weather.dayMinutes), gapDays apart. It gets well with medicine, at the clinic, or by itself after restHours. */
  vet: { medicine: string; visitPrice: number; chance: number; perWeek: number[]; gapDays: number; restHours: number };
  /** For each step a player buys. w and h: all the ground inside the fence. soil and paths: how many tiles can be plowed, and made into paths. rows, like farm.size, is only for apps from before that. */
  land: { w: number; h: number; rows: number; soil: number; paths: number; price: number; trees: number }[];
  trees: Record<string, Tree>;
  /** Cutting a tree down: what the woodcutter asks, and the wood it gives. young: from one that is still growing. */
  cutting: { price: number; young: number; wood: Record<string, number> };
  /** The key of a recipe is also the item it makes. One batch fills one spot, and takes the same time for any amount. */
  /** spotPrices: for each extra spot. Recipes with a price are bought at the Craft Shop. */
  craft: { spots: number; spotPrices: number[]; batch: number; recipes: Record<string, { needs: Record<string, number | undefined>; seconds: number; price?: number }> };
  weather: WeatherCatalog;
  pets: PetCatalog;
  cash: CashCatalog;
  forest: ForestCatalog;
  festivals: FestivalCatalog;
  help: HelpCatalog;
  bazaar: BazaarCatalog;
  barangay: BarangayCatalog;
  energy: Energy;
  fishing: Fishing;
  /** size: how wide bought land is. yard: all the ground inside the fence of the first land. gate: the way in, which stays free. More land reaches further east and south, and takes the gate south. */
  farm: { size: number; paths: string[]; yard: Rect; gate: Rect };
  levels: LevelCatalog;
  /** Also the house and the field. An animal lives in the building with its own name. */
  buildings: Record<string, Building>;
  /** Farm decorations. Those without a price are made with Craft, or come from a festival or the barangay farm. The key is also the item kept in the bag. Solid ones cannot be walked through. */
  decor: Record<string, { price?: number; solid: boolean }>;
  album: AlbumCatalog;
  ranch: RanchCatalog;
  nursery: NurseryCatalog;
  house: { paintPrice: number; roof: string[]; walls: string[]; tiers: HomeTier[] }; // the first colors are free
  quests: QuestCatalog;
  party: PartyCatalog;
  greetings: Record<string, { text: string; move: string }>;
  moves: Record<string, { name: string; stays?: boolean }>; // those that stay last until the player walks
  hairstyles: Record<string, string[]>; // for each body, the free ones first. The first one is used when none was chosen.
  avatar: Record<string, string[]>; // what a player can choose for each part. The first one is used when none was chosen.
  bank: BankCatalog;
  health: HealthCatalog;
  vehicles: VehicleCatalog;
  horses: HorseCatalog;
  supplies: SuppliesCatalog;
  pests: PestCatalog;
  deliveries: DeliveryCatalog;
  room: RoomCatalog; // the inside of every house
  greenhouse: GreenhouseCatalog;
  show: ShowCatalog;
  heartsPerDay: number; // for farms a player likes
  /** Gifts between friends. Anything that can be sold can be given. */
  post: { perDay: number; most: number; mailbox: number; notes: Record<string, string> };
  dealDiscount: number; // at the Clothing Shop, on a few things each day
  wardrobePrices: Record<string, Record<string, number>>; // paid once. What is not listed here is free.
};
export const catalog: Catalog = catalogJson;

export class GameError extends Error {
  readonly status: number;
  readonly code: string;
  readonly reason: string | undefined; // free text for the player
  constructor(status: number, code: string, reason?: string) {
    super(code);
    this.status = status;
    this.code = code;
    this.reason = reason;
  }
}

export type Params = Record<string, unknown>;

/** For whatever a look leaves out. Looks from before the adventurers, and older apps, never name an outfit without meaning the overalls. */
const plainAvatar: Record<string, string> = { ...Object.fromEntries(Object.entries(catalog.avatar).map(([part, options]) => [part, options[0]!])), outfit: 'overalls' };

/** The hair of an adventurer that is most like a hairstyle from before. The others get the first one. */
const hairdoLike: Record<'man' | 'woman', Record<string, string>> = {
  man: { parted: '2', swept: '2', crew: '3', undercut: '3', spiky: '4', curly: '5', locks: '5' },
  woman: { bob: '2', pixie: '2', short: '2', crew: '2', bun: '3', twinbuns: '3', topknot: '3', braids: '4', sidebraid: '4', long: '5', wavy: '5', curls: '5', halfup: '5' },
};

const lookPrice = (part: string, choice: string) => catalog.wardrobePrices[part]?.[choice] ?? 0;

/** What the Clothing Shop sells cheaper on this day, as "part:choice" -> price. An adventurer has clothes of their own, so for them it is a hat and an extra. */
export function dealsOf(day: number, outfit = 'adventurer'): Record<string, number> {
  const pick = (parts: string[]) =>
    parts
      .flatMap((part) => Object.keys(catalog.wardrobePrices[part]!).map((choice) => `${part}:${choice}`))
      .sort((a, b) => (hash(`${day}:${a}`) < hash(`${day}:${b}`) ? -1 : 1))[0]!;
  return Object.fromEntries(
    (outfit === 'adventurer' ? [['hat'], ['extra']] : [['outfit'], ['print'], ['shoes'], ['hat', 'extra']]).map((parts) => {
      const deal = pick(parts);
      const [part, choice] = deal.split(':') as [string, string];
      return [deal, Math.round(lookPrice(part, choice) * (1 - catalog.dealDiscount))];
    }),
  );
}

/** Older versions of the app send only some parts. The rest get the first choice.
 *  Men and women have their own hairstyles, but hair somebody already wears stays allowed. */
function validAvatar(chosen: unknown, worn: Record<string, string> = {}): Record<string, string> {
  if (!chosen || typeof chosen !== 'object') throw new GameError(400, 'bad_avatar');
  const avatar = { ...plainAvatar };
  for (const [part, options] of Object.entries(catalog.avatar)) {
    const value = (chosen as Params)[part];
    if (value === undefined) continue;
    if (typeof value !== 'string' || !options.includes(value)) throw new GameError(400, 'bad_avatar');
    avatar[part] = value;
  }
  const styles = catalog.hairstyles[avatar.body!]!;
  if ((chosen as Params).style === undefined) avatar.style = styles[0]!;
  const same = worn.body === avatar.body && worn.style === avatar.style;
  if (!styles.includes(avatar.style!) && !same) throw new GameError(400, 'bad_avatar');
  return avatar;
}
const MAX_QTY = 999;
const MOST_WORK = 200; // tiles in one request
const SEEN_EVERY_MS = 30_000;
const REQUEST_KEEP_MS = 7 * 24 * 3600 * 1000;

const SCHEMA = `
CREATE TABLE IF NOT EXISTS players (
  id INTEGER PRIMARY KEY,
  token_hash TEXT NOT NULL UNIQUE, -- unused since schema 1: logins live in sessions
  name TEXT NOT NULL,
  avatar TEXT NOT NULL,
  coins INTEGER NOT NULL CHECK (coins >= 0),
  rev INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS inventory (
  player_id INTEGER NOT NULL REFERENCES players(id),
  item TEXT NOT NULL,
  qty INTEGER NOT NULL CHECK (qty >= 0),
  PRIMARY KEY (player_id, item)
) STRICT;
CREATE TABLE IF NOT EXISTS plantings (
  player_id INTEGER NOT NULL REFERENCES players(id),
  x INTEGER NOT NULL,
  y INTEGER NOT NULL,
  crop TEXT NOT NULL,
  planted_at INTEGER NOT NULL,
  ready_at INTEGER NOT NULL,
  PRIMARY KEY (player_id, x, y)
) STRICT;
CREATE TABLE IF NOT EXISTS animals (
  id INTEGER PRIMARY KEY,
  player_id INTEGER NOT NULL REFERENCES players(id),
  kind TEXT NOT NULL,
  name TEXT NOT NULL,
  born_at INTEGER NOT NULL,
  grown_at INTEGER NOT NULL,
  ready_at INTEGER -- NULL while hungry
) STRICT;
CREATE INDEX IF NOT EXISTS animals_by_player ON animals (player_id, kind);
CREATE TABLE IF NOT EXISTS sick_animals (
  animal_id INTEGER PRIMARY KEY, -- the last time each animal was ill
  player_id INTEGER NOT NULL REFERENCES players(id),
  since INTEGER NOT NULL,
  until INTEGER NOT NULL
) STRICT;
CREATE INDEX IF NOT EXISTS sick_by_player ON sick_animals (player_id);
CREATE TABLE IF NOT EXISTS sessions (
  token_hash TEXT PRIMARY KEY,
  player_id INTEGER NOT NULL REFERENCES players(id),
  created_at INTEGER NOT NULL,
  seen_at INTEGER NOT NULL
) STRICT;
CREATE INDEX IF NOT EXISTS sessions_by_player ON sessions (player_id);
CREATE TABLE IF NOT EXISTS identities (
  provider TEXT NOT NULL, -- 'email' or 'facebook'
  subject TEXT NOT NULL, -- the address, or the Facebook user id
  player_id INTEGER NOT NULL REFERENCES players(id),
  label TEXT NOT NULL, -- shown to the player and admin
  created_at INTEGER NOT NULL,
  PRIMARY KEY (provider, subject),
  UNIQUE (player_id, provider)
) STRICT;
CREATE TABLE IF NOT EXISTS faces ( -- profile pictures from Facebook, shown only to the player themself
  subject TEXT PRIMARY KEY, -- the Facebook user id
  picture BLOB NOT NULL,
  taken_at INTEGER NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS pending_identities (
  token_hash TEXT PRIMARY KEY,
  provider TEXT NOT NULL,
  subject TEXT NOT NULL,
  label TEXT NOT NULL,
  expires_at INTEGER NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS requests (
  player_id INTEGER NOT NULL REFERENCES players(id),
  request_id TEXT NOT NULL,
  fingerprint TEXT NOT NULL,
  result TEXT NOT NULL,
  at INTEGER NOT NULL,
  PRIMARY KEY (player_id, request_id)
) STRICT;
CREATE TABLE IF NOT EXISTS decor (
  player_id INTEGER NOT NULL REFERENCES players(id),
  x INTEGER NOT NULL,
  y INTEGER NOT NULL,
  kind TEXT NOT NULL,
  PRIMARY KEY (player_id, x, y)
) STRICT;
CREATE TABLE IF NOT EXISTS crafts (
  id INTEGER PRIMARY KEY,
  player_id INTEGER NOT NULL REFERENCES players(id),
  item TEXT NOT NULL,
  qty INTEGER NOT NULL,
  ready_at INTEGER NOT NULL
) STRICT;
CREATE INDEX IF NOT EXISTS crafts_by_player ON crafts (player_id);
CREATE TABLE IF NOT EXISTS trees (
  player_id INTEGER NOT NULL REFERENCES players(id),
  x INTEGER NOT NULL,
  y INTEGER NOT NULL,
  kind TEXT NOT NULL,
  planted_at INTEGER NOT NULL,
  grown_at INTEGER NOT NULL,
  ready_at INTEGER NOT NULL, -- when the next fruit can be picked
  PRIMARY KEY (player_id, x, y)
) STRICT;
CREATE TABLE IF NOT EXISTS casts (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  item TEXT NOT NULL, -- what will bite. Players only learn it by catching it
  bite_at INTEGER NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS house_paint (
  player_id INTEGER PRIMARY KEY REFERENCES players(id),
  roof TEXT NOT NULL,
  walls TEXT NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS hidden_players (
  player_id INTEGER NOT NULL REFERENCES players(id),
  hidden_id INTEGER NOT NULL REFERENCES players(id),
  PRIMARY KEY (player_id, hidden_id)
) STRICT;
CREATE INDEX IF NOT EXISTS hidden_by_hidden ON hidden_players (hidden_id);
CREATE TABLE IF NOT EXISTS reports (
  reporter_id INTEGER NOT NULL REFERENCES players(id),
  player_id INTEGER NOT NULL REFERENCES players(id),
  name TEXT NOT NULL, -- the name that was reported
  at INTEGER NOT NULL,
  PRIMARY KEY (reporter_id, player_id)
) STRICT;
CREATE INDEX IF NOT EXISTS reports_by_player ON reports (player_id);
CREATE TABLE IF NOT EXISTS reported_words (
  reporter_id INTEGER NOT NULL,
  player_id INTEGER NOT NULL,
  said TEXT NOT NULL, -- the last things the reporter read from them, one on each line. No other chat is ever kept.
  PRIMARY KEY (reporter_id, player_id),
  FOREIGN KEY (reporter_id, player_id) REFERENCES reports (reporter_id, player_id) ON DELETE CASCADE
) STRICT;
CREATE TABLE IF NOT EXISTS friends (
  id INTEGER PRIMARY KEY,
  asker INTEGER NOT NULL REFERENCES players(id),
  answerer INTEGER NOT NULL REFERENCES players(id),
  status TEXT NOT NULL, -- 'asked', 'friends' or 'declined'
  at INTEGER NOT NULL
) STRICT;
CREATE UNIQUE INDEX IF NOT EXISTS friends_pair ON friends (min(asker, answerer), max(asker, answerer));
CREATE INDEX IF NOT EXISTS friends_by_asker ON friends (asker);
CREATE INDEX IF NOT EXISTS friends_by_answerer ON friends (answerer);
CREATE TABLE IF NOT EXISTS gifts (
  id INTEGER PRIMARY KEY,
  sender INTEGER REFERENCES players(id), -- NULL when the sender erased their account
  receiver INTEGER NOT NULL REFERENCES players(id),
  item TEXT NOT NULL,
  qty INTEGER NOT NULL,
  note TEXT NOT NULL,
  at INTEGER NOT NULL,
  opened_at INTEGER -- NULL while it waits in the mailbox
) STRICT;
CREATE INDEX IF NOT EXISTS gifts_by_receiver ON gifts (receiver, opened_at);
CREATE INDEX IF NOT EXISTS gifts_by_sender ON gifts (sender, at);`;

const FEED = 'feed';
/** Actions that bring in something new, which counts for the farming ranks. Buying, gifts and rewards do not. */
const HARVESTS = new Set(['harvest', 'collect', 'pick', 'reel', 'take_crafts', 'cut_pots']);
/** Who may visit a farm, as stored in players.visits_open. */
const VISITS = ['nobody', 'everyone', 'friends'];
export const validName = (value: unknown) => {
  const name = typeof value === 'string' ? value.trim() : '';
  if (!/^[\p{L}\p{N} _-]{2,16}$/u.test(name)) throw new GameError(400, 'bad_name');
  return name;
};
export const hash = (s: string) => createHash('sha256').update(s).digest('hex');

export function validToken(token: unknown): string {
  if (typeof token !== 'string' || !/^[0-9a-f]{64}$/.test(token)) throw new GameError(400, 'bad_token');
  return hash(token);
}

/** All game rules. The clock is injected so timers can be tested without waiting. */
export class Game {
  readonly db: DatabaseSync;
  readonly now: () => number;
  /** Lets other parts erase what they store about a player. */
  readonly beforeDelete: ((playerId: number) => void)[] = [];
  /** Actions of other parts, such as the post office. */
  readonly moreActions: Record<string, (playerId: number, p: Params) => object> = {};
  readonly weather: Weather;
  /** Tests replace this. */
  random: () => number = Math.random;
  quests: Quests;
  readonly ranks: Ranks;
  private room: Room;
  readonly homes: Homes;
  readonly ranch: Ranch;
  readonly layout: Layout;
  readonly levels: Levels;
  readonly nursery: Nursery;
  readonly greenhouse: Greenhouse;
  readonly show: Show;
  readonly album: Album;
  private bank: Bank;
  private health: Health;
  readonly garage: Garage;
  readonly stable: Stable;
  private supplies: Supplies;
  private workshop: Workshop;
  private forest: Forest;
  festivals: Festivals;
  helpers: Helpers;
  bazaar: Bazaar;
  barangay: Barangay;
  private pests: Pests;
  private deliveries: Deliveries;
  pets: Pets;
  wallet: Wallet;

  constructor(dbPath: string, now: () => number = Date.now) {
    this.db = new DatabaseSync(dbPath);
    this.now = now;
    this.weather = new Weather(now);
    this.db.exec('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON;');
    this.db.exec(SCHEMA + QUEST_SCHEMA + RANK_SCHEMA + ROOM_SCHEMA + BANK_SCHEMA + HEALTH_SCHEMA + GARAGE_SCHEMA + STABLE_SCHEMA + WORKSHOP_SCHEMA + PETS_SCHEMA + FOREST_SCHEMA + FESTIVAL_SCHEMA + HELP_SCHEMA + BAZAAR_SCHEMA + BARANGAY_SCHEMA + DELIVERY_SCHEMA + HOME_SCHEMA + ALBUM_SCHEMA + RANCH_SCHEMA + LAYOUT_SCHEMA + SHOW_SCHEMA + GREENHOUSE_SCHEMA + WALLET_SCHEMA + PARTY_SCHEMA);
    this.quests = new Quests(this.db, now, (id, { coins, items }) => {
      if (coins) this.db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(coins, id);
      for (const [item, qty] of Object.entries(items ?? {})) if (qty) this.addItem(id, item, qty);
    });
    this.ranks = new Ranks(this);
    this.homes = new Homes(this);
    this.ranch = new Ranch(this);
    this.layout = new Layout(this);
    this.levels = new Levels(this);
    this.nursery = new Nursery(this);
    this.greenhouse = new Greenhouse(this);
    this.show = new Show(this);
    this.album = new Album(this);
    this.room = new Room(this);
    this.bank = new Bank(this);
    this.health = new Health(this);
    this.garage = new Garage(this);
    this.stable = new Stable(this);
    this.supplies = new Supplies(this);
    this.workshop = new Workshop(this);
    this.forest = new Forest(this);
    this.helpers = new Helpers(this);
    this.bazaar = new Bazaar(this);
    this.barangay = new Barangay(this);
    this.pests = new Pests(this);
    this.deliveries = new Deliveries(this);
    this.festivals = new Festivals(this, this.quests);
    this.pets = new Pets(this);
    this.wallet = new Wallet(this);
    this.beforeDelete.push((id) => this.ranks.forget(id));
    this.moreActions.give_heart = (id) => this.ranks.giveHeart(id);
    this.moreActions.see_trophies = (id) => this.ranks.seen(id);
    this.db.prepare('DELETE FROM requests WHERE at < ?').run(now() - REQUEST_KEEP_MS);
    this.transaction(() => {
      this.migrate();
      for (const p of this.db.prepare('SELECT id FROM players').all()) this.giveGifts(Number(p.id));
    });
  }

  close() {
    this.db.close();
  }

  private migrate() {
    const { user_version } = this.db.prepare('PRAGMA user_version').get()!;
    if (Number(user_version) < 1) {
      this.db.exec(`INSERT OR IGNORE INTO sessions (token_hash, player_id, created_at, seen_at)
        SELECT token_hash, id, created_at,
          max(created_at, coalesce((SELECT max(at) FROM requests WHERE player_id = players.id), 0)) FROM players;
        PRAGMA user_version = 1;`);
    }
    if (Number(user_version) < 2) this.db.exec('ALTER TABLE players ADD COLUMN suspended_reason TEXT; PRAGMA user_version = 2;');
    if (Number(user_version) < 3) this.db.exec('ALTER TABLE players ADD COLUMN visits_open INTEGER NOT NULL DEFAULT 1; PRAGMA user_version = 3;');
    if (Number(user_version) < 4)
      this.db.exec(`ALTER TABLE players ADD COLUMN energy INTEGER NOT NULL DEFAULT 100;
        ALTER TABLE players ADD COLUMN energy_at INTEGER NOT NULL DEFAULT 0; -- when it was last counted
        PRAGMA user_version = 4;`);
    if (Number(user_version) < 5) this.db.exec('ALTER TABLE players ADD COLUMN land INTEGER NOT NULL DEFAULT 1; PRAGMA user_version = 5;');
    if (Number(user_version) < 6)
      this.db.exec(`ALTER TABLE players ADD COLUMN wardrobe TEXT NOT NULL DEFAULT '[]'; -- bought choices, such as "shoes:sneakers"
        PRAGMA user_version = 6;`);
    if (Number(user_version) < 7) this.db.exec('ALTER TABLE plantings ADD COLUMN fertilized INTEGER NOT NULL DEFAULT 0; PRAGMA user_version = 7;');
    if (Number(user_version) < 8) this.db.exec('ALTER TABLE plantings ADD COLUMN watered INTEGER NOT NULL DEFAULT 0; PRAGMA user_version = 8;'); // by a friend
    if (Number(user_version) < 9)
      this.db.exec(`ALTER TABLE plantings ADD COLUMN pest TEXT; -- NULL for most crops
        ALTER TABLE plantings ADD COLUMN pest_at INTEGER; -- when it comes, or came
        PRAGMA user_version = 9;`);
    if (Number(user_version) < 10)
      this.db.exec(`ALTER TABLE animals ADD COLUMN fur TEXT NOT NULL DEFAULT 'plain plain'; -- the colors of coat and markings
        ALTER TABLE animals ADD COLUMN rest_until INTEGER NOT NULL DEFAULT 0; -- after having a baby
        PRAGMA user_version = 10;`);
    if (Number(user_version) < 11) this.db.exec('ALTER TABLE furniture ADD COLUMN storey INTEGER NOT NULL DEFAULT 1; PRAGMA user_version = 11;'); // 2 is upstairs
    if (Number(user_version) < 12)
      // Farms from before keep their look, and whoever has animals keeps their pens and the barn.
      this.db.exec(`ALTER TABLE players ADD COLUMN points INTEGER NOT NULL DEFAULT 0; -- for levels
        UPDATE players SET points = ${this.levels.needs(catalog.animals.llama!.level!) / 2}; -- they have a llama already. Version 16 doubles it
        ALTER TABLE players ADD COLUMN settled INTEGER NOT NULL DEFAULT 1; -- 0 until the player chose both places
        INSERT OR IGNORE INTO quest_progress (player_id, day, quest, amount, done)
          SELECT player_id, 0, 'coop', 1, 1 FROM quest_progress WHERE quest = 'chicken' AND done = 1 UNION SELECT player_id, 0, 'coop', 1, 1 FROM animals WHERE kind = 'chicken';
        PRAGMA user_version = 12;`);
    if (!this.db.prepare('PRAGMA table_info(buildings)').all().some((c) => c.name === 'turn'))
      this.db.exec(`ALTER TABLE buildings ADD COLUMN turn INTEGER NOT NULL DEFAULT 0; -- quarter turns to the left
        ALTER TABLE players ADD COLUMN soil_more INTEGER NOT NULL DEFAULT 0; -- plowed tiles beyond what the land allows, for farms from before`);
    if (Number(user_version) < 12) for (const p of this.db.prepare('SELECT id FROM players').all()) this.layout.asBefore(Number(p.id));
    if (Number(user_version) < 13) {
      // The first land became 30 by 30, and each step after it 30 more both ways.
      for (const p of this.db.prepare('SELECT id FROM players').all()) this.layout.refit(Number(p.id));
      this.db.exec('PRAGMA user_version = 13;');
    }
    if (Number(user_version) < 14) {
      // Every tile of the field is the player's own choice from now on.
      for (const p of this.db.prepare('SELECT id FROM players').all()) this.layout.freeField(Number(p.id));
      this.db.exec('PRAGMA user_version = 14;');
    }
    if (Number(user_version) < 15) {
      // Everyone from before becomes an adventurer too. Colors, hat, extras and all that was bought stay, and the hair is the one most like the old.
      const dress = this.db.prepare('UPDATE players SET avatar = ?, rev = rev + 1 WHERE id = ?');
      for (const p of this.db.prepare('SELECT id, avatar FROM players').all()) {
        const look = JSON.parse(String(p.avatar)) as Record<string, string>;
        if (look.outfit === 'adventurer') continue;
        const hairdo = hairdoLike[look.body === 'woman' ? 'woman' : 'man'][look.style ?? ''] ?? '1';
        dress.run(JSON.stringify({ ...look, outfit: 'adventurer', hairdo }), Number(p.id));
      }
      this.db.exec('PRAGMA user_version = 15;');
    }
    if (Number(user_version) < 16)
      // Levels need twice the points from now on, and everyone keeps the level they have. Farms from before have a field already.
      this.db.exec(`UPDATE players SET points = points * 2;
        INSERT OR IGNORE INTO quest_progress (player_id, day, quest, amount, done) SELECT id, 0, 'plow', 6, 1 FROM players WHERE settled = 1;
        DELETE FROM buildings WHERE kind = 'field';
        PRAGMA user_version = 16;`);
  }

  /** The client makes the secret token, so repeating a lost registration returns the same player. */
  register(token: unknown, body: Params) {
    const tokenHash = validToken(token);
    const name = validName(body.name);
    const avatar = validAvatar(body.avatar);
    if (Object.entries(avatar).some(([part, choice]) => lookPrice(part, choice))) throw new GameError(400, 'bad_avatar');
    return this.transaction(() => {
      const existing = this.sessionPlayer(tokenHash);
      if (existing !== null) return this.state(existing);
      const { lastInsertRowid } = this.db
        .prepare('INSERT INTO players (token_hash, name, avatar, coins, created_at, settled) VALUES (?, ?, ?, ?, ?, 0)')
        .run(randomUUID(), name, JSON.stringify(avatar), catalog.starter.coins, this.now());
      const id = Number(lastInsertRowid);
      for (const [item, qty] of Object.entries(catalog.starter.items)) this.addItem(id, item, qty);
      this.layout.begin(id);
      this.giveGifts(id);
      this.startSession(tokenHash, id);
      this.claimPendingIdentity(tokenHash, id);
      return this.state(id);
    });
  }

  sessionPlayer(tokenHash: string): number | null {
    const row = this.db.prepare('SELECT player_id FROM sessions WHERE token_hash = ?').get(tokenHash);
    return row ? Number(row.player_id) : null;
  }

  checkSuspended(playerId: number) {
    const { suspended_reason } = this.db.prepare('SELECT suspended_reason FROM players WHERE id = ?').get(playerId)!;
    if (suspended_reason !== null) throw new GameError(403, 'suspended', String(suspended_reason));
  }

  /** Erases a player and everything stored about them. Cannot be undone. */
  deletePlayer(id: number) {
    this.transaction(() => {
      for (const erase of this.beforeDelete) erase(id);
      for (const table of ['pots', 'greenhouses', 'orders', 'houses', 'ranches', 'buildings', 'ground', 'felled', 'album', 'deeds', 'titles', 'festival_days', 'festival_stars', 'forest_spots', 'pets', 'pet_rules', 'paid_goods', 'cash', 'workshops', 'recipes', 'vehicles', 'health', 'savings', 'rooms', 'furniture', 'stairs', 'dividers', 'trees', 'casts', 'crafts', 'decor', 'house_paint', 'quest_progress', 'sessions', 'identities', 'requests', 'plantings', 'sick_animals', 'horses', 'animals', 'inventory'])
        this.db.prepare(`DELETE FROM ${table} WHERE player_id = ?`).run(id);
      this.db.prepare('DELETE FROM hidden_players WHERE player_id = ? OR hidden_id = ?').run(id, id);
      this.db.prepare('DELETE FROM reports WHERE player_id = ? OR reporter_id = ?').run(id, id);
      this.db.prepare('DELETE FROM players WHERE id = ?').run(id);
    });
  }

  startSession(tokenHash: string, playerId: number) {
    const at = this.now();
    this.db
      .prepare(
        `INSERT INTO sessions (token_hash, player_id, created_at, seen_at) VALUES (?, ?, ?, ?)
         ON CONFLICT DO UPDATE SET player_id = excluded.player_id, seen_at = excluded.seen_at`,
      )
      .run(tokenHash, playerId, at, at);
  }

  /** Someone who proved an email or Facebook account before making a farmer gets it linked to the new farm. */
  private claimPendingIdentity(tokenHash: string, playerId: number) {
    const p = this.db.prepare('SELECT * FROM pending_identities WHERE token_hash = ? AND expires_at > ?').get(tokenHash, this.now());
    if (!p) return;
    this.db
      .prepare('INSERT INTO identities (provider, subject, player_id, label, created_at) VALUES (?, ?, ?, ?, ?) ON CONFLICT DO NOTHING')
      .run(p.provider, p.subject, playerId, p.label, this.now());
    this.db.prepare('DELETE FROM pending_identities WHERE token_hash = ?').run(tokenHash);
  }

  authenticate(token: string): number {
    const id = this.sessionPlayer(hash(token));
    if (id === null) throw new GameError(401, 'unauthorized');
    this.checkSuspended(id);
    this.ranks.settle();
    const now = this.now();
    this.db.prepare('UPDATE sessions SET seen_at = ? WHERE token_hash = ? AND seen_at < ?').run(now, hash(token), now - SEEN_EVERY_MS);
    return id;
  }

  private look(playerId: number): Record<string, string> {
    const { avatar } = this.db.prepare('SELECT avatar FROM players WHERE id = ?').get(playerId)!;
    return { ...plainAvatar, ...(JSON.parse(String(avatar)) as Record<string, string>) };
  }

  state(playerId: number) {
    const p = this.db.prepare('SELECT name, avatar, wardrobe, coins, rev, visits_open, land FROM players WHERE id = ?').get(playerId)!;
    const inventory: Record<string, number> = {};
    for (const r of this.db.prepare('SELECT item, qty FROM inventory WHERE player_id = ? AND qty > 0').all(playerId))
      inventory[String(r.item)] = Number(r.qty);
    const plantings = this.db
      .prepare('SELECT x, y, crop, planted_at AS plantedAt, ready_at AS readyAt, fertilized, watered, pest, pest_at AS pestAt FROM plantings WHERE player_id = ? ORDER BY y, x')
      .all(playerId)
      .map((r) => Object.assign({ ...r }, { fertilized: Boolean(r.fertilized), watered: Boolean(r.watered) }));
    const animals = this.db
      .prepare(
        `SELECT id, kind, name, born_at AS bornAt, grown_at AS grownAt, ready_at AS readyAt, until AS sickUntil, fur, rest_until AS restUntil
         FROM animals LEFT JOIN sick_animals ON animal_id = id AND until > ? WHERE animals.player_id = ? ORDER BY id`,
      )
      .all(this.now(), playerId)
      .map((r) => ({ ...r }) as Record<string, unknown>);
    for (const { id, coat, cloth } of this.stable.horses(playerId)) Object.assign(animals.find((a) => a.id === id)!, { coat, cloth });
    const account: Record<string, string> = {};
    for (const r of this.db.prepare('SELECT provider, label FROM identities WHERE player_id = ?').all(playerId))
      account[String(r.provider)] = String(r.label);
    const face = this.db.prepare("SELECT taken_at FROM faces JOIN identities ON provider = 'facebook' AND identities.subject = faces.subject WHERE player_id = ?").get(playerId);
    return {
      serverTime: this.now(),
      weather: this.weather.forecast(),
      rev: Number(p.rev),
      name: String(p.name),
      face: face ? Number(face.taken_at) : null, // when their Facebook picture was taken over
      avatar: { ...plainAvatar, ...(JSON.parse(String(p.avatar)) as Record<string, string>) },
      wardrobe: JSON.parse(String(p.wardrobe)) as string[],
      coins: Number(p.coins),
      cash: this.wallet.balance(playerId),
      energy: this.energy(playerId),
      level: this.levels.view(playerId),
      inventory,
      plantings,
      animals,
      account,
      quests: this.quests.state(playerId),
      deals: dealsOf(this.quests.today(), this.look(playerId).outfit),
      decor: this.db.prepare('SELECT x, y, kind FROM decor WHERE player_id = ? ORDER BY y, x').all(playerId).map((r) => ({ ...r })),
      trees: this.db
        .prepare('SELECT x, y, kind, planted_at AS plantedAt, grown_at AS grownAt, ready_at AS readyAt FROM trees WHERE player_id = ? ORDER BY y, x')
        .all(playerId)
        .map((r) => ({ ...r })),
      crafts: this.db.prepare('SELECT item, qty, ready_at AS readyAt FROM crafts WHERE player_id = ? ORDER BY id').all(playerId).map((r) => ({ ...r })),
      house: { ...this.paint(playerId), ...this.homes.view(playerId) },
      album: this.album.view(playerId),
      ranch: this.ranch.view(playerId),
      layout: this.layout.view(playerId),
      ground: this.layout.tiles(playerId),
      greenhouse: this.greenhouse.view(playerId),
      room: this.room.view(playerId),
      bank: this.bank.view(playerId),
      health: this.health.view(playerId),
      vehicles: this.garage.vehicles(playerId),
      ride: this.stable.look(playerId) ?? this.garage.riding(playerId),
      horse: this.stable.ridden(playerId)?.id ?? null,
      pets: this.pets.view(playerId),
      petRules: this.pets.rules(playerId),
      forest: this.forest.view(playerId),
      festival: this.festivals.view(playerId),
      helpers: this.helpers.view(playerId),
      bazaar: this.bazaar.view(playerId),
      barangay: this.barangay.view(playerId),
      orders: this.deliveries.view(playerId),
      workshop: { spots: this.workshop.spots(playerId), recipes: this.workshop.recipes(playerId) },
      visits: VISITS[Number(p.visits_open)]!,
      land: Number(p.land),
      gifts: this.giftsWaiting(playerId),
      trophies: this.ranks.trophies(playerId),
    };
  }

  giftsWaiting(playerId: number) {
    return Number(this.db.prepare('SELECT count(*) AS n FROM gifts WHERE receiver = ? AND opened_at IS NULL').get(playerId)!.n);
  }

  guideDone(playerId: number) {
    return this.quests.guideDone(playerId);
  }

  /** When today began, for everyone. */
  dayStart() {
    return this.quests.dayStart(this.quests.today());
  }

  /** Runs one player action at most once per requestId, inside a single transaction. */
  act(playerId: number, action: string, body: Params) {
    const all = { ...this.actions, ...this.animalActions, ...this.buildActions, ...this.craftActions, ...this.foodActions, ...this.fishingActions, ...this.treeActions, ...this.moreActions };
    const handler = Object.hasOwn(all, action) ? all[action] : action === 'work_field' ? () => ({}) : undefined;
    if (!handler) throw new GameError(404, 'not_found');
    const { requestId, ...params } = body;
    if (typeof requestId !== 'string' || !/^[\w-]{8,64}$/.test(requestId)) throw new GameError(400, 'bad_request_id');
    const fingerprint = hash(JSON.stringify([action, Object.entries(params).sort(([a], [b]) => (a < b ? -1 : 1))]));

    return this.transaction(() => {
      const done = this.db
        .prepare('SELECT fingerprint, result FROM requests WHERE player_id = ? AND request_id = ?')
        .get(playerId, requestId);
      if (done) {
        if (done.fingerprint !== fingerprint) throw new GameError(409, 'request_id_reused');
        return { result: JSON.parse(String(done.result)), state: this.state(playerId) };
      }
      const ran = action === 'work_field' ? this.workField(playerId, params) : this.run(playerId, action, handler, params);
      const result = { ...ran, help: this.helpIfBroke(playerId) };
      this.db
        .prepare('INSERT INTO requests (player_id, request_id, fingerprint, result, at) VALUES (?, ?, ?, ?, ?)')
        .run(playerId, requestId, fingerprint, JSON.stringify(result), this.now());
      this.db.prepare('UPDATE players SET rev = rev + 1 WHERE id = ?').run(playerId);
      return { result, state: this.state(playerId) };
    });
  }

  /** One action, and everything that follows from it. */
  private run(playerId: number, action: string, handler: (playerId: number, p: Params) => object, params: Params) {
    const outcome = handler(playerId, params) as { item?: string; kind?: string; planted?: string; qty?: number; fed?: number; items?: Record<string, number> };
    const goods = HARVESTS.has(action) || action === 'gather' ? (outcome.items ?? { [outcome.item!]: outcome.qty! }) : {};
    if (HARVESTS.has(action)) this.ranks.earn(playerId, goods);
    const { found, finished: pages } = this.album.add(playerId, goods);
    const effort = catalog.energy.costs[action];
    if (effort && !this.health.boosted(playerId)) this.addEnergy(playerId, -effort);
    const level = this.levels.earn(playerId, action);
    const came = level ? this.giveGifts(playerId) : [];
    const { finished } = this.track(playerId, action, outcome.item ?? outcome.kind ?? outcome.planted, outcome.qty ?? outcome.fed ?? 1);
    return { ...outcome, quests: [...finished, ...pages], ...(found.length ? { found } : {}), ...(level ? { level, came } : {}) };
  }

  /** Plants, harvests or fertilizes many tiles at once. Each one counts as if it was done alone; those where it is not possible are skipped. */
  private workField(playerId: number, p: Params) {
    const { what, tiles } = p;
    if (typeof what !== 'string' || !['plant', 'harvest', 'fertilize'].includes(what)) throw new GameError(400, 'bad_request');
    if (!Array.isArray(tiles) || tiles.length === 0 || tiles.length > MOST_WORK) throw new GameError(400, 'bad_request');
    const handler = this.actions[what]!;
    const all = { what, done: 0, items: {} as Record<string, number>, eaten: 0, quests: [] as unknown[], found: [] as unknown[], came: [] as string[] };
    let [level, problem]: [number | undefined, GameError | undefined] = [undefined, undefined];
    for (const tile of tiles) {
      const [x, y] = Array.isArray(tile) ? tile : [];
      this.db.exec('SAVEPOINT tile');
      try {
        const one = this.run(playerId, what, handler, { x, y, crop: p.crop }) as { item?: string; qty?: number; eaten?: number; quests: unknown[]; found?: unknown[]; level?: number; came?: string[] };
        all.done++;
        if (one.item) all.items[one.item] = (all.items[one.item] ?? 0) + (one.qty ?? 0);
        all.eaten += one.eaten ?? 0;
        all.quests.push(...one.quests);
        all.found.push(...(one.found ?? []));
        all.came.push(...(one.came ?? []));
        level = one.level ?? level;
      } catch (e) {
        this.db.exec('ROLLBACK TO tile');
        if (!(e instanceof GameError)) throw e;
        problem = e;
      }
      this.db.exec('RELEASE tile');
      if (problem?.code === 'not_enough_items') break; // no seeds left
    }
    if (!all.done) throw problem!;
    const { found, came, ...rest } = all;
    return { ...rest, ...(found.length ? { found } : {}), ...(level ? { level, came } : {}), ...(problem?.code === 'not_enough_items' ? { ranOut: true } : {}) };
  }

  /** Counts towards the quests and the festival. */
  private track(playerId: number, event: string, of: string | undefined, qty: number) {
    const [quests, festival] = [this.quests, this.festivals].map((each) => each.record(playerId, event, of, qty)) as [ReturnType<Quests['record']>, ReturnType<Quests['record']>];
    const goals = this.album.record(playerId, event, qty);
    return { finished: [...quests.finished, ...festival.finished, ...goals], changed: quests.changed || festival.changed || goals.length > 0 };
  }

  /** A friend harvests for the owner. It all counts as the owner's own work. Call inside a transaction. */
  harvestFor(owner: number, action: 'harvest' | 'pick', p: Params) {
    // Friends pick the bugs off first, so their help never costs the owner anything.
    if (action === 'harvest' && Number.isInteger(p.x) && Number.isInteger(p.y)) this.pests.clear(owner, p.x as number, p.y as number, 1);
    const { item, qty } = (action === 'pick' ? this.treeActions.pick! : this.actions.harvest!)(owner, p) as { item: string; qty: number };
    this.ranks.earn(owner, { [item]: qty });
    this.album.add(owner, { [item]: qty });
    this.track(owner, action, item, qty);
    return { item, qty };
  }

  /** For things done outside act(), such as visiting the town. Returns the finished quests, or null if nothing changed. */
  recordQuest(playerId: number, event: string) {
    return this.transaction(() => {
      const { finished, changed } = this.track(playerId, event, undefined, 1);
      if (changed) this.db.prepare('UPDATE players SET rev = rev + 1 WHERE id = ?').run(playerId);
      return changed ? finished : null;
    });
  }

  private actions: Record<string, (playerId: number, p: Params) => object> = {
    plant: (id, p) => {
      const { x, y } = this.tile(id, p);
      const crop = typeof p.crop === 'string' && Object.hasOwn(catalog.crops, p.crop) ? catalog.crops[p.crop] : undefined;
      if (!crop) throw new GameError(400, 'unknown_crop');
      if (!this.layout.isField(id, x, y)) throw new GameError(409, 'not_field');
      this.needFree(id, x, y);
      this.takeItem(id, crop.seed, 1);
      const at = this.now();
      this.db
        .prepare('INSERT INTO plantings (player_id, x, y, crop, planted_at, ready_at) VALUES (?, ?, ?, ?, ?, ?)')
        .run(id, x, y, String(p.crop), at, this.weather.ripeAt(at, crop.growSeconds / this.supplies.growthAt(id, x, y)));
      this.pests.plan(id, x, y);
      return { planted: p.crop };
    },

    harvest: (id, p) => {
      const { x, y } = this.tile(id, p);
      const row = this.db.prepare('SELECT crop, ready_at FROM plantings WHERE player_id = ? AND x = ? AND y = ?').get(id, x, y);
      if (!row) throw new GameError(409, 'nothing_planted');
      if (this.now() < Number(row.ready_at)) throw new GameError(409, 'not_ready');
      const crop = catalog.crops[String(row.crop)];
      const reach = this.supplies.hasBasket(id) ? 1 : 0;
      const cut = this.db
        .prepare('DELETE FROM plantings WHERE player_id = ? AND crop = ? AND ready_at <= ? AND abs(x - ?) <= ? AND abs(y - ?) <= ? RETURNING pest, pest_at, ready_at')
        .all(id, String(row.crop), this.now(), x, reach, y, reach);
      const eaten = cut.filter((c) => this.pests.isThere(c)).length * (crop.yield - Math.ceil(crop.yield * catalog.pests.leaves));
      const qty = crop.yield * cut.length - eaten;
      this.addItem(id, crop.produce, qty);
      return { item: crop.produce, qty, eaten };
    },

    fertilize: (id, p) => {
      const { x, y } = this.tile(id, p);
      return this.supplies.fertilize(id, x, y);
    },

    sell: (id, p) => {
      const { item, qty, price } = this.trade(p, 'sellPrice');
      this.takeItem(id, item, qty);
      this.db.prepare('UPDATE players SET coins = coins + ? WHERE id = ?').run(price * qty, id);
      return { item, qty, coins: price * qty };
    },

    buy: (id, p) => {
      const { item, qty, price } = this.trade(p, 'buyPrice');
      const mine = this.db.prepare('SELECT 1 FROM inventory WHERE player_id = ? AND item = ? AND qty > 0').get(id, item);
      if (catalog.items[item].once && (qty > 1 || mine)) throw new GameError(409, 'already_owned');
      const cost = price * qty;
      this.pay(id, cost);
      this.addItem(id, item, qty);
      return { item, qty, coins: -cost };
    },
  };

  private animalActions: Record<string, (playerId: number, p: Params) => object> = {
    buy_animal: (id, p) => {
      const { kind, animal } = this.animal(p);
      if (animal.buyPrice === undefined) throw new GameError(400, 'not_traded');
      if (!this.ranch.hasPen(id, kind)) throw new GameError(409, 'no_pen');
      if (this.countAnimals(id, kind) >= this.ranch.places(id, kind)) throw new GameError(409, 'pen_full');
      this.pay(id, animal.buyPrice);
      this.nursery.born(id, kind, kind === 'horse' ? undefined : this.nursery.shopFur());
      return { kind, coins: -animal.buyPrice };
    },

    /** Feeds as many hungry adults as the player has feed for. */
    feed: (id, p) => {
      const { kind, animal } = this.animal(p);
      const now = this.now();
      const sick = this.sickAnimals(id);
      const hungry = this.db
        .prepare('SELECT id FROM animals WHERE player_id = ? AND kind = ? AND ready_at IS NULL AND grown_at <= ? ORDER BY id')
        .all(id, kind, now)
        .filter((row) => !sick.some((s) => s.id === row.id));
      if (hungry.length === 0) throw new GameError(409, sick.some((s) => s.kind === kind) ? 'too_sick_to_eat' : 'nobody_hungry');
      const stock = this.db.prepare('SELECT qty FROM inventory WHERE player_id = ? AND item = ?').get(id, FEED);
      const fed = Math.min(hungry.length, Math.floor(Number(stock?.qty ?? 0) / animal.feed));
      if (fed === 0) throw new GameError(409, 'not_enough_feed');
      this.takeItem(id, FEED, fed * animal.feed);
      const update = this.db.prepare('UPDATE animals SET ready_at = ? WHERE id = ?');
      for (const row of hungry.slice(0, fed)) update.run(now + animal.produceSeconds * 1000, row.id);
      return { kind, fed };
    },

    collect: (id, p) => {
      const { kind, animal } = this.animal(p);
      const gave = this.db
        .prepare('UPDATE animals SET ready_at = NULL WHERE player_id = ? AND kind = ? AND ready_at <= ? RETURNING id')
        .all(id, kind, this.now())
        .map((row) => Number(row.id));
      const qty = gave.length;
      if (qty === 0) throw new GameError(409, 'nothing_to_collect');
      this.addItem(id, animal.produce, qty);
      const sick = animal.gift ? undefined : this.maySicken(id, gave).find(() => this.random() < this.ranch.illChance(id));
      if (sick !== undefined) this.sicken(id, sick);
      return { item: animal.produce, qty, sick: sick !== undefined };
    },

    /** One dose for one animal of this kind. */
    heal: (id, p) => {
      const { kind } = this.animal(p);
      const patient = this.sickAnimals(id).find((s) => s.kind === kind);
      if (!patient) throw new GameError(409, 'nobody_sick');
      this.takeItem(id, catalog.vet.medicine, 1);
      this.cure(patient.id);
      return { kind, healed: 1 };
    },

    /** The vet looks after every sick animal at once. */
    vet_visit: (id) => {
      const patients = this.sickAnimals(id);
      if (patients.length === 0) throw new GameError(409, 'nobody_sick');
      const cost = patients.length * catalog.vet.visitPrice;
      this.pay(id, cost);
      for (const patient of patients) this.cure(patient.id);
      return { healed: patients.length, coins: -cost };
    },

    rename: (id, p) => {
      const name = validName(p.name);
      if (!Number.isInteger(p.animalId)) throw new GameError(400, 'unknown_animal');
      const r = this.db.prepare('UPDATE animals SET name = ? WHERE id = ? AND player_id = ?').run(name, p.animalId as number, id);
      if (r.changes !== 1) throw new GameError(400, 'unknown_animal');
      return { name };
    },
  };

  /** What visitors may see. No coins, bag, account or quests. Null when the owner does not want this visitor. */
  publicFarm(playerId: number, toFriend: boolean) {
    const { name, plantings, trees, animals, decor, house, ranch, layout, ground, room, land, visits, trophies, horse, greenhouse } = this.state(playerId);
    return visits === 'everyone' || (visits === 'friends' && toFriend) ? { name, plantings, trees, animals: animals.filter((a) => a.id !== horse), decor, house, ranch: { ...ranch, greenhouse: greenhouse.step }, layout, ground, room: { walls: room.walls, floor: room.floor, furniture: room.furniture, upstairs: room.upstairs, stairs: room.stairs && { ...room.stairs, owned: [] }, dividers: room.dividers, dividersUp: room.dividersUp }, pets: this.pets.atHome(playerId), land, trophies: trophies.map(({ board, place }) => ({ board, place })) } : null;
  }

  private buildActions: Record<string, (playerId: number, p: Params) => object> = {
    /** Uses one from the bag, or buys one. */
    place_decor: (id, p) => {
      const { x, y } = this.tile(id, p);
      const { kind } = p;
      if (typeof kind !== 'string' || !Object.hasOwn(catalog.decor, kind)) throw new GameError(400, 'unknown_decor');
      this.needFree(id, x, y);
      const fromBag = this.db.prepare('UPDATE inventory SET qty = qty - 1 WHERE player_id = ? AND item = ? AND qty > 0').run(id, kind).changes === 1;
      const cost = fromBag ? 0 : catalog.decor[kind].price;
      if (cost === undefined) throw new GameError(409, 'make_it_first');
      if (cost) this.pay(id, cost);
      this.db.prepare('INSERT INTO decor (player_id, x, y, kind) VALUES (?, ?, ?, ?)').run(id, x, y, kind);
      return { kind, coins: -cost };
    },

    /** Goes back into the bag, so moving things is free. */
    remove_decor: (id, p) => {
      const { x, y } = this.tile(id, p);
      const row = this.db.prepare('SELECT kind FROM decor WHERE player_id = ? AND x = ? AND y = ?').get(id, x, y);
      if (!row) throw new GameError(409, 'nothing_here');
      this.db.prepare('DELETE FROM decor WHERE player_id = ? AND x = ? AND y = ?').run(id, x, y);
      this.addItem(id, String(row.kind), 1);
      return { kind: row.kind };
    },

    set_visits: (id, p) => {
      const { who } = p;
      if (typeof who !== 'string' || !VISITS.includes(who)) throw new GameError(400, 'bad_request');
      this.db.prepare('UPDATE players SET visits_open = ? WHERE id = ?').run(VISITS.indexOf(who), id);
      return { who };
    },

    /** Names the land it wants, so pressing twice never buys two. */
    expand_land: (id, p) => {
      const now = catalog.land.indexOf(this.land(id)) + 1;
      if (now === catalog.land.length) throw new GameError(409, 'no_more_land');
      if (p.land !== now + 1) throw new GameError(409, 'bad_request');
      const { w, h, price } = catalog.land[now];
      const before = catalog.land[now - 1];
      this.pay(id, price);
      this.db.prepare('UPDATE players SET land = ? WHERE id = ?').run(now + 1, id);
      return { land: now + 1, tiles: w * h - before.w * before.h, coins: -price };
    },

    /** Wears a look, and first buys whatever in it the player does not have yet. */
    dress: (id, p) => {
      const worn = this.look(id);
      const avatar = validAvatar(p.avatar, worn);
      const owned = JSON.parse(String(this.db.prepare('SELECT wardrobe FROM players WHERE id = ?').get(id)!.wardrobe)) as string[];
      const wanted = Object.entries(avatar).filter(([part, choice]) => lookPrice(part, choice) && !owned.includes(`${part}:${choice}`));
      const deals = p.shop === true ? dealsOf(this.quests.today(), worn.outfit) : {};
      const cost = wanted.reduce((sum, [part, choice]) => sum + (deals[`${part}:${choice}`] ?? lookPrice(part, choice)), 0);
      if (p.price !== undefined && p.price !== cost) throw new GameError(409, 'price_changed'); // the player saw yesterday's deals
      if (cost) this.pay(id, cost);
      this.db
        .prepare('UPDATE players SET avatar = ?, wardrobe = ? WHERE id = ?')
        .run(JSON.stringify(avatar), JSON.stringify([...owned, ...wanted.map(([part, choice]) => `${part}:${choice}`)]), id);
      return { coins: -cost, bought: wanted.length };
    },

    paint_house: (id, p) => {
      const { roof, walls } = p;
      const { house } = catalog;
      if (typeof roof !== 'string' || typeof walls !== 'string' || !house.roof.includes(roof) || !house.walls.includes(walls)) throw new GameError(400, 'bad_color');
      const now = this.paint(id);
      if (now.roof === roof && now.walls === walls) throw new GameError(409, 'same_color');
      this.pay(id, house.paintPrice);
      this.db
        .prepare('INSERT INTO house_paint (player_id, roof, walls) VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET roof = excluded.roof, walls = excluded.walls')
        .run(id, roof, walls);
      return { roof, walls, coins: -house.paintPrice };
    },
  };

  private craftActions: Record<string, (playerId: number, p: Params) => object> = {
    craft: (id, p) => {
      const { item, qty } = p;
      const { batch, recipes } = catalog.craft;
      if (typeof item !== 'string' || !Object.hasOwn(recipes, item)) throw new GameError(400, 'unknown_recipe');
      if (!Number.isInteger(qty) || (qty as number) < 1 || (qty as number) > batch) throw new GameError(400, 'bad_quantity');
      if (!this.workshop.knows(id, item)) throw new GameError(409, 'recipe_locked');
      const { n } = this.db.prepare('SELECT count(*) AS n FROM crafts WHERE player_id = ?').get(id)!;
      if (Number(n) >= this.workshop.spots(id)) throw new GameError(409, 'spots_full');
      const { needs, seconds } = recipes[item];
      for (const [need, each] of Object.entries(needs)) if (each) this.takeItem(id, need, each * (qty as number));
      this.db.prepare('INSERT INTO crafts (player_id, item, qty, ready_at) VALUES (?, ?, ?, ?)').run(id, item, qty as number, this.now() + seconds * 1000);
      return { item, qty };
    },

    /** Puts everything that is finished into the bag. */
    take_crafts: (id) => {
      const done = this.db.prepare('DELETE FROM crafts WHERE player_id = ? AND ready_at <= ? RETURNING item, qty').all(id, this.now());
      if (done.length === 0) throw new GameError(409, 'nothing_to_collect');
      const items: Record<string, number> = {};
      for (const { item, qty } of done) items[String(item)] = (items[String(item)] ?? 0) + Number(qty);
      for (const [item, qty] of Object.entries(items)) this.addItem(id, item, qty);
      return { items };
    },
  };

  private foodActions: Record<string, (playerId: number, p: Params) => object> = {
    eat: (id, p) => {
      const { item } = p;
      const { food } = catalog.energy;
      const gives = typeof item === 'string' && Object.hasOwn(food, item) ? food[item] : undefined;
      if (!gives) throw new GameError(400, 'not_food');
      this.takeItem(id, item as string, 1);
      return { item, energy: this.eat(id, gives) };
    },

    eat_out: (id, p) => {
      const { item } = p;
      const menu = Object.values(catalog.energy.menus).find((m) => typeof item === 'string' && Object.hasOwn(m, item));
      const dish = menu?.[item as string];
      if (!dish) throw new GameError(400, 'not_food');
      this.pay(id, dish.price);
      return { item, coins: -dish.price, energy: this.eat(id, dish.energy) };
    },
  };

  private treeActions: Record<string, (playerId: number, p: Params) => object> = {
    plant_tree: (id, p) => {
      const { x, y } = this.tile(id, p);
      const { kind } = p;
      if (typeof kind !== 'string' || !Object.hasOwn(catalog.trees, kind)) throw new GameError(400, 'unknown_tree');
      this.needFree(id, x, y);
      const { n } = this.db.prepare('SELECT count(*) AS n FROM trees WHERE player_id = ?').get(id)!;
      if (Number(n) >= this.land(id).trees) throw new GameError(409, 'too_many_trees');
      const tree = catalog.trees[kind];
      this.takeItem(id, tree.sapling, 1);
      const at = this.now();
      const grownAt = this.weather.ripeAt(at, tree.growSeconds);
      this.db.prepare('INSERT INTO trees (player_id, x, y, kind, planted_at, grown_at, ready_at) VALUES (?, ?, ?, ?, ?, ?, ?)').run(id, x, y, kind, at, grownAt, grownAt);
      return { kind };
    },

    pick: (id, p) => {
      const { x, y, tree, readyAt } = this.treeAt(id, p);
      const at = this.now();
      if (at < readyAt) throw new GameError(409, 'not_ready');
      this.db.prepare('UPDATE trees SET ready_at = ? WHERE player_id = ? AND x = ? AND y = ?').run(this.weather.ripeAt(at, tree.regrowSeconds), id, x, y);
      this.addItem(id, tree.produce, tree.yield);
      return { item: tree.produce, qty: tree.yield };
    },

    /** Gives the sapling back, but the growing starts over. */
    remove_tree: (id, p) => {
      const { x, y, tree } = this.treeAt(id, p);
      this.db.prepare('DELETE FROM trees WHERE player_id = ? AND x = ? AND y = ?').run(id, x, y);
      this.addItem(id, tree.sapling, 1);
      return { item: tree.sapling };
    },

    /** Fruit trees and those that only look nice. The wood can be sold or used. */
    cut_tree: (id, p) => {
      const { x, y } = this.tile(id, p);
      const { price, young, wood } = catalog.cutting;
      const tree = this.db.prepare('SELECT kind, grown_at FROM trees WHERE player_id = ? AND x = ? AND y = ?').get(id, x, y);
      const pretty = this.db.prepare('SELECT kind FROM decor WHERE player_id = ? AND x = ? AND y = ?').get(id, x, y);
      // One that grew in the meadow before the player came.
      const kind = tree || pretty || p.wild === undefined ? String((tree ?? pretty)?.kind) : this.layout.fell(id, x, y, p.wild);
      if (!Object.hasOwn(wood, kind)) throw new GameError(409, 'nothing_here');
      const qty = tree && this.now() < Number(tree.grown_at) ? young : wood[kind]!;
      this.pay(id, price);
      if (tree || pretty) this.db.prepare(`DELETE FROM ${tree ? 'trees' : 'decor'} WHERE player_id = ? AND x = ? AND y = ?`).run(id, x, y);
      this.addItem(id, 'wood', qty);
      return { item: 'wood', qty, coins: -price };
    },
  };

  private treeAt(id: number, p: Params) {
    const { x, y } = this.tile(id, p);
    const row = this.db.prepare('SELECT kind, ready_at FROM trees WHERE player_id = ? AND x = ? AND y = ?').get(id, x, y);
    if (!row) throw new GameError(409, 'nothing_here');
    return { x, y, tree: catalog.trees[String(row.kind)], readyAt: Number(row.ready_at) };
  }

  private fishingActions: Record<string, (playerId: number, p: Params) => object> = {
    /** A new cast replaces the last one, so a fish that got away needs no cleaning up. */
    cast: (id) => {
      const { bait, waitSeconds, windowSeconds } = catalog.fishing;
      this.takeItem(id, bait, 1);
      const [least, most] = waitSeconds as [number, number];
      const waitMs = Math.round((least + (most - least) * this.random()) * 1000);
      this.db
        .prepare('INSERT INTO casts (player_id, item, bite_at) VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET item = excluded.item, bite_at = excluded.bite_at')
        .run(id, this.whatBites(), this.now() + waitMs);
      return { waitMs, windowMs: windowSeconds * 1000 };
    },

    reel: (id) => {
      const { windowSeconds, graceSeconds } = catalog.fishing;
      const cast = this.db.prepare('SELECT item, bite_at FROM casts WHERE player_id = ?').get(id);
      const late = this.now() - Number(cast?.bite_at);
      if (!cast || late < 0 || late > (windowSeconds + graceSeconds) * 1000) throw new GameError(409, 'got_away');
      this.db.prepare('DELETE FROM casts WHERE player_id = ?').run(id);
      this.addItem(id, String(cast.item), 1);
      return { item: cast.item, qty: 1 };
    },
  };

  private whatBites(): string {
    const weather = this.weather.current();
    const fish = Object.entries(catalog.fishing.fish).filter(
      ([, f]) => (!f.when || f.when === (this.weather.isNight() ? 'night' : 'day')) && (!f.weather || f.weather.includes(weather)),
    );
    let pick = this.random() * fish.reduce((sum, [, f]) => sum + f.chance, 0);
    for (const [item, { chance }] of fish) if ((pick -= chance) < 0) return item;
    return fish[0]![0];
  }

  eat(id: number, gives: number) {
    const before = this.energy(id).amount;
    if (before >= catalog.energy.max) throw new GameError(409, 'not_hungry');
    this.addEnergy(id, gives);
    return this.energy(id).amount - before;
  }

  /** `at` is when the amount was last whole, so the client can count on from there. */
  private energy(id: number) {
    const { max, restSeconds } = catalog.energy;
    const p = this.db.prepare('SELECT energy, energy_at FROM players WHERE id = ?').get(id)!;
    const rested = Math.max(0, Math.floor((this.now() - Number(p.energy_at)) / (restSeconds * 1000)));
    const amount = Number(p.energy) + rested;
    return amount >= max ? { amount: max, at: this.now() } : { amount, at: Number(p.energy_at) + rested * restSeconds * 1000 };
  }

  private addEnergy(id: number, change: number) {
    const { amount, at } = this.energy(id);
    this.db.prepare('UPDATE players SET energy = ?, energy_at = ? WHERE id = ?').run(Math.min(catalog.energy.max, Math.max(0, amount + change)), at, id);
  }

  private paint(id: number): { roof: string; walls: string } {
    const row = this.db.prepare('SELECT roof, walls FROM house_paint WHERE player_id = ?').get(id);
    return { roof: String(row?.roof ?? catalog.house.roof[0]), walls: String(row?.walls ?? catalog.house.walls[0]) };
  }

  private needFree(id: number, x: number, y: number) {
    for (const table of ['plantings', 'decor', 'trees'])
      if (this.db.prepare(`SELECT 1 FROM ${table} WHERE player_id = ? AND x = ? AND y = ?`).get(id, x, y)) throw new GameError(409, 'tile_occupied');
  }

  private animal(p: Params) {
    const { kind } = p;
    if (typeof kind !== 'string' || !Object.hasOwn(catalog.animals, kind)) throw new GameError(400, 'unknown_animal');
    return { kind, animal: catalog.animals[kind] };
  }

  private sickAnimals(id: number) {
    return this.db
      .prepare('SELECT id, kind FROM animals JOIN sick_animals ON animal_id = id WHERE animals.player_id = ? AND until > ? ORDER BY id')
      .all(id, this.now())
      .map((row) => ({ id: Number(row.id), kind: String(row.kind) }));
  }

  /** Those that may feel ill now. Nobody does on the farm of a newcomer, soon after another one, or once enough did this week. No animal does twice in a week. */
  private maySicken(id: number, animals: number[]) {
    if (!this.quests.guideDone(id)) return [];
    const { perWeek, gapDays } = catalog.vet;
    const day = catalog.weather.dayMinutes * 60_000;
    const week = Math.floor(this.now() / (7 * day));
    const ill = this.db.prepare('SELECT animal_id AS id, since FROM sick_animals WHERE player_id = ?').all(id);
    if (ill.some((row) => this.now() - Number(row.since) < gapDays * day)) return [];
    const already = ill.filter((row) => Number(row.since) >= week * 7 * day).map((row) => Number(row.id));
    const [least, most] = perWeek as [number, number];
    const allowed = least + (parseInt(hash(`ill:${id}:${week}`).slice(0, 8), 16) % (most - least + 1));
    return already.length < allowed ? animals.filter((animal) => !already.includes(animal)) : [];
  }

  sicken(playerId: number, animalId: number) {
    this.db
      .prepare('INSERT INTO sick_animals (animal_id, player_id, since, until) VALUES (?, ?, ?, ?) ON CONFLICT DO UPDATE SET since = excluded.since, until = excluded.until')
      .run(animalId, playerId, this.now(), this.now() + catalog.vet.restHours * 3_600_000);
  }

  private cure(animalId: number) {
    this.db.prepare('UPDATE sick_animals SET until = ? WHERE animal_id = ?').run(this.now(), animalId);
  }

  private countAnimals(id: number, kind: string) {
    return Number(this.db.prepare('SELECT count(*) AS n FROM animals WHERE player_id = ? AND kind = ?').get(id, kind)!.n);
  }

  /** Safe to repeat. Runs for new players, at each new level, and at start-up for players from before a gift existed. */
  private giveGifts(id: number): string[] {
    this.room.moveIn(id);
    const came: string[] = [];
    for (const [kind, animal] of Object.entries(catalog.animals))
      if (animal.gift && this.levels.view(id).level >= (animal.level ?? 1) && this.countAnimals(id, kind) === 0) {
        this.nursery.born(id, kind);
        came.push(kind);
      }
    return came;
  }

  /** Feed and animals can swallow the last coins, so a player with no way to earn gets a few seeds. */
  private helpIfBroke(id: number): number {
    const { coins, inventory, plantings, crafts } = this.state(id);
    const seeds = Object.values(catalog.crops).map((c) => c.seed);
    const canEarn =
      plantings.length > 0 ||
      crafts.length > 0 ||
      this.bank.saved(id) > 0 ||
      this.bazaar.hasStall(id) ||
      coins >= Math.min(...seeds.map((s) => catalog.items[s].buyPrice ?? Infinity)) ||
      Object.keys(inventory).some((item) => seeds.includes(item) || catalog.items[item].sellPrice !== undefined);
    if (canEarn) return 0;
    const { item, qty } = catalog.helpWhenBroke;
    this.addItem(id, item, qty);
    return qty;
  }

  pay(id: number, cost: number) {
    const paid = this.db.prepare('UPDATE players SET coins = coins - ? WHERE id = ? AND coins >= ?').run(cost, id, cost);
    if (paid.changes !== 1) throw new GameError(409, 'not_enough_coins');
  }

  land(id: number) {
    return catalog.land[Number(this.db.prepare('SELECT land FROM players WHERE id = ?').get(id)!.land) - 1];
  }

  private tile(id: number, p: Params) {
    const { x, y } = p;
    if (!Number.isInteger(x) || !Number.isInteger(y)) throw new GameError(400, 'bad_tile');
    const [tx, ty] = [x as number, y as number];
    if (!this.layout.isOpen(id, tx, ty)) throw new GameError(400, 'bad_tile');
    return { x: tx, y: ty };
  }

  private trade(p: Params, side: 'buyPrice' | 'sellPrice') {
    const { item, qty } = p;
    if (!Number.isInteger(qty) || (qty as number) < 1 || (qty as number) > MAX_QTY) throw new GameError(400, 'bad_quantity');
    const price = typeof item === 'string' && Object.hasOwn(catalog.items, item) ? catalog.items[item][side] : undefined;
    if (price === undefined) throw new GameError(400, 'not_traded');
    return { item: item as string, qty: qty as number, price };
  }

  addItem(id: number, item: string, qty: number) {
    this.db
      .prepare('INSERT INTO inventory (player_id, item, qty) VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET qty = qty + excluded.qty')
      .run(id, item, qty);
  }

  takeItem(id: number, item: string, qty: number) {
    const r = this.db.prepare('UPDATE inventory SET qty = qty - ? WHERE player_id = ? AND item = ? AND qty >= ?').run(qty, id, item, qty);
    if (r.changes !== 1) throw new GameError(409, 'not_enough_items');
  }

  transaction<T>(fn: () => T): T {
    this.db.exec('BEGIN IMMEDIATE');
    try {
      const value = fn();
      this.db.exec('COMMIT');
      return value;
    } catch (e) {
      this.db.exec('ROLLBACK');
      throw e;
    }
  }
}
