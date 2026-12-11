export type MutationType = 'Normal' | 'Golden' | 'Galaxy';

export type WeatherType =
  | 'None'
  | 'SunnyBoost'
  | 'BubbleRain'
  | 'RainbowRain'
  | 'Starfall'
  | 'DoubleRain'
  | 'SuperSun'
  | 'GalaxyRain'
  | 'GoldenStarfall'
  | 'CosmicStorm';

export interface CropConfig {
  name: string;
  tier: 'Common' | 'Uncommon' | 'Rare' | 'Epic' | 'Legendary';
  seedCost: number;
  growTime: number;
  sellValue: number;
  color: string;
}

export interface ToolTier {
  name: string;
  cost: number;
}

export interface WeatherItem {
  key: Exclude<WeatherType, 'None'>;
  label: string;
  description: string;
  cost: number;
  duration: number;
  boost: number;
}

export interface ConsumableItem {
  key: string;
  label: string;
  description: string;
  cost: number;
  effect: 'instantGrow' | 'superWater' | 'doublePayout' | 'luckBoost' | 'harvestFever';
  duration: number;
  cooldownSeconds: number;
}

export interface PetConfig {
  key: string;
  name: string;
  bodyColor: string;
  wingColor: string;
  wingSize: number;
  bodySize: number;
  flightSpeed: number;
  flightHeight: number;
  orbitRadius: number;
  cost: number;
}

export interface LandSlotConfig {
  id: string;
  label: string;
  description: string;
  center: [number, number, number];
  size: [number, number, number];
  price: number;
}

export const MUTATION_MULTIPLIERS: Record<MutationType, number> = {
  Normal: 1,
  Golden: 3,
  Galaxy: 5,
};

export const CROPS: CropConfig[] = [
  { name: 'Sunberry', tier: 'Common', seedCost: 10, growTime: 10, sellValue: 40, color: '#ffd700' },
  { name: 'Glowmelon', tier: 'Common', seedCost: 20, growTime: 16, sellValue: 90, color: '#78ff8c' },
  { name: 'Cloudpuff', tier: 'Common', seedCost: 25, growTime: 20, sellValue: 110, color: '#c8b4ff' },
  { name: 'Honeydew', tier: 'Common', seedCost: 35, growTime: 26, sellValue: 160, color: '#b4ffaa' },
  { name: 'Moonbean', tier: 'Uncommon', seedCost: 50, growTime: 34, sellValue: 240, color: '#bedcff' },
  { name: 'Starberry', tier: 'Uncommon', seedCost: 55, growTime: 38, sellValue: 280, color: '#ffe66e' },
  { name: 'Mintleaf', tier: 'Uncommon', seedCost: 65, growTime: 44, sellValue: 340, color: '#6ee6a0' },
  { name: 'Starfruit', tier: 'Rare', seedCost: 80, growTime: 48, sellValue: 420, color: '#ffff78' },
  { name: 'RainbowRose', tier: 'Rare', seedCost: 100, growTime: 54, sellValue: 600, color: '#ff78c8' },
  { name: 'Dragonpeach', tier: 'Rare', seedCost: 120, growTime: 60, sellValue: 720, color: '#ff785a' },
  { name: 'Firebloom', tier: 'Rare', seedCost: 140, growTime: 66, sellValue: 850, color: '#ff8c3c' },
  { name: 'Icepetal', tier: 'Rare', seedCost: 160, growTime: 72, sellValue: 980, color: '#aae6ff' },
  { name: 'Crystalvine', tier: 'Epic', seedCost: 200, growTime: 84, sellValue: 1200, color: '#96f0ff' },
  { name: 'Goldsnap', tier: 'Epic', seedCost: 240, growTime: 96, sellValue: 1500, color: '#ffd75a' },
  { name: 'Shadowroot', tier: 'Epic', seedCost: 280, growTime: 108, sellValue: 1800, color: '#6e5aa0' },
  { name: 'Stardustmelon', tier: 'Legendary', seedCost: 340, growTime: 120, sellValue: 2400, color: '#c8aaff' },
  { name: 'Moonglow', tier: 'Legendary', seedCost: 400, growTime: 135, sellValue: 2900, color: '#dcf0ff' },
  { name: 'Sunfire', tier: 'Legendary', seedCost: 480, growTime: 150, sellValue: 3500, color: '#ffb43c' },
  { name: 'Cosmosflower', tier: 'Legendary', seedCost: 560, growTime: 165, sellValue: 4200, color: '#be78ff' },
  { name: 'Galaxygrape', tier: 'Legendary', seedCost: 680, growTime: 185, sellValue: 5200, color: '#a064dc' },
];

export const CROP_MAP: Record<string, CropConfig> = Object.fromEntries(
  CROPS.map((c) => [c.name, c]),
);

export const COMBO_TIERS = [1.5, 2.25, 3.0];
export const COMBO_WINDOW_SECONDS = 12;
export const COMBO_DECAY_SECONDS = 3;

export const SHOP_RESTOCK_SECONDS = 180;

export const TOOLS: Record<'wateringCan' | 'harvestBasket', { name: string; tiers: ToolTier[] }> = {
  wateringCan: {
    name: 'Watering Can',
    tiers: [
      { name: 'Copper', cost: 150 },
      { name: 'Iron', cost: 450 },
      { name: 'Gold', cost: 1200 },
      { name: 'Diamond', cost: 3500 },
      { name: 'Rainbow', cost: 9000 },
    ],
  },
  harvestBasket: {
    name: 'Harvest Basket',
    tiers: [
      { name: 'Copper', cost: 200 },
      { name: 'Iron', cost: 550 },
      { name: 'Gold', cost: 1500 },
      { name: 'Diamond', cost: 4500 },
      { name: 'Rainbow', cost: 11000 },
    ],
  },
};

export const WEATHER_SHOP: WeatherItem[] = [
  {
    key: 'SunnyBoost',
    label: 'Sunny Boost',
    description: '2x crop growth for 5 minutes.',
    cost: 150,
    duration: 300,
    boost: 2,
  },
  {
    key: 'BubbleRain',
    label: 'Bubble Rain',
    description: 'Gentle rain that auto-waters all crops for 2 min.',
    cost: 250,
    duration: 120,
    boost: 1,
  },
  {
    key: 'RainbowRain',
    label: 'Rainbow Rain',
    description: '3x growth + colorful rain for 4 min.',
    cost: 500,
    duration: 240,
    boost: 3,
  },
  {
    key: 'Starfall',
    label: 'Starfall',
    description: 'Stars fall and may mutate mature crops. 6 min.',
    cost: 800,
    duration: 360,
    boost: 1,
  },
  {
    key: 'DoubleRain',
    label: 'Double Rain',
    description: 'Heavy rain, auto-waters crops twice (+80%). 4 min.',
    cost: 700,
    duration: 240,
    boost: 1,
  },
  {
    key: 'SuperSun',
    label: 'Super Sun',
    description: '3x crop growth under a giant golden sun. 5 min.',
    cost: 600,
    duration: 300,
    boost: 3,
  },
  {
    key: 'GalaxyRain',
    label: 'Galaxy Rain',
    description: '3x growth + deep space rain for 5 min.',
    cost: 1200,
    duration: 300,
    boost: 3,
  },
  {
    key: 'GoldenStarfall',
    label: 'Golden Starfall',
    description: 'Golden stars fall, big mutations + 2x growth. 7 min.',
    cost: 1800,
    duration: 420,
    boost: 2,
  },
  {
    key: 'CosmicStorm',
    label: 'Cosmic Storm',
    description: '4x growth + stars + heavy rain all at once. 6 min.',
    cost: 3000,
    duration: 360,
    boost: 4,
  },
];

export const CONSUMABLES: ConsumableItem[] = [
  {
    key: 'instantGrow',
    label: 'Instant Grow Fertilizer',
    description: 'All currently planted crops immediately reach 100% maturity.',
    cost: 220,
    effect: 'instantGrow',
    duration: 0,
    cooldownSeconds: 20,
  },
  {
    key: 'superWater',
    label: 'Super Water Canister',
    description: 'Waters every plot on the island and jumps growth +80%.',
    cost: 140,
    effect: 'superWater',
    duration: 0,
    cooldownSeconds: 15,
  },
  {
    key: 'doublePayout',
    label: 'Double Payout Elixir',
    description: '2x coin payouts from harvests and cart deliveries for 2 minutes.',
    cost: 350,
    effect: 'doublePayout',
    duration: 120,
    cooldownSeconds: 30,
  },
  {
    key: 'luckBoost',
    label: 'Golden Luck Charm',
    description: 'Boosts Golden & Galaxy mutation odds on harvests for 2 minutes.',
    cost: 420,
    effect: 'luckBoost',
    duration: 120,
    cooldownSeconds: 30,
  },
  {
    key: 'harvestFever',
    label: 'Harvest Fever',
    description: '3x coin payouts on every harvest and delivery for 60 seconds.',
    cost: 650,
    effect: 'harvestFever',
    duration: 60,
    cooldownSeconds: 45,
  },
];

export const PETS: PetConfig[] = [
  {
    key: 'fairy',
    name: 'Sky Fairy',
    bodyColor: '#dc96f0',
    wingColor: '#aa6ed2',
    wingSize: 1.5,
    bodySize: 0.7,
    flightSpeed: 2.2,
    flightHeight: 4.0,
    orbitRadius: 2.6,
    cost: 1200,
  },
  {
    key: 'drake',
    name: 'Night Drake',
    bodyColor: '#5a468c',
    wingColor: '#322350',
    wingSize: 1.9,
    bodySize: 0.9,
    flightSpeed: 2.0,
    flightHeight: 4.5,
    orbitRadius: 3.0,
    cost: 1800,
  },
  {
    key: 'dragon',
    name: 'Sky Dragon',
    bodyColor: '#dc463c',
    wingColor: '#78281e',
    wingSize: 2.2,
    bodySize: 1.0,
    flightSpeed: 1.8,
    flightHeight: 5.0,
    orbitRadius: 3.4,
    cost: 2500,
  },
  {
    key: 'griffin',
    name: 'Golden Griffin',
    bodyColor: '#e6be5a',
    wingColor: '#b48c32',
    wingSize: 2.3,
    bodySize: 1.0,
    flightSpeed: 1.9,
    flightHeight: 4.8,
    orbitRadius: 3.6,
    cost: 3500,
  },
  {
    key: 'phoenix',
    name: 'Phoenix',
    bodyColor: '#ff8228',
    wingColor: '#ff5a14',
    wingSize: 2.2,
    bodySize: 1.0,
    flightSpeed: 2.4,
    flightHeight: 5.4,
    orbitRadius: 3.4,
    cost: 5000,
  },
];

// Coordinates scaled to a compact, walkable 3D island (~1 unit = 2.5 studs)
export const LAND_SLOTS: LandSlotConfig[] = [
  {
    id: 'east1',
    label: 'East Meadow',
    description: 'A lush meadow east of the island with extra growing space.',
    center: [38, 0, 0],
    size: [18, 2.6, 18],
    price: 800,
  },
  {
    id: 'west1',
    label: 'West Meadow',
    description: 'A quiet meadow west of the island with extra growing space.',
    center: [-38, 0, 0],
    size: [18, 2.6, 18],
    price: 800,
  },
  {
    id: 'south1',
    label: 'South Grove',
    description: 'A wooded grove south of the island past the Cloud Market.',
    center: [0, 0, 48],
    size: [20, 2.6, 18],
    price: 1000,
  },
  {
    id: 'se1',
    label: 'Southeast Highlands',
    description: 'Highlands to the southeast with open farming land.',
    center: [31, 0, 28],
    size: [16, 2.6, 16],
    price: 1400,
  },
  {
    id: 'sw1',
    label: 'Southwest Highlands',
    description: 'Highlands to the southwest with open farming land.',
    center: [-31, 0, 28],
    size: [16, 2.6, 16],
    price: 1400,
  },
  {
    id: 'far_east',
    label: 'Far East Sanctuary',
    description: 'A distant sanctuary reachable across the eastern bridge.',
    center: [60, 0, 0],
    size: [16, 2.6, 16],
    price: 2500,
  },
];

export const PALETTE = {
  grass: '#58cc72',
  grassDark: '#43ad5a',
  soil: '#b88250',
  soilDark: '#734d2e',
  wood: '#8b5a2b',
  woodDark: '#603c1e',
  cream: '#fff8e7',
  cloud: '#f8fafc',
  blush: '#fce7f3',
  gold: '#ffd76e',
  glass: '#b4ebfa',
  stone: '#c4beb2',
  stoneDark: '#8c867a',
  leaf: '#4ab66a',
  leafDark: '#308246',
  bark: '#66442a',
  metal: '#8894a4',
  bridge: ['#ff6f91', '#ffaa69', '#ffe578', '#6ee787', '#69d2ff', '#879bff', '#c891ff'],
};

export const PLOT_POSITIONS: [number, number, number][] = [
  [-7.5, 0, -10.5],
  [0, 0, -10.5],
  [7.5, 0, -10.5],
  [-7.5, 0, -3.5],
  [0, 0, -3.5],
  [7.5, 0, -3.5],
];

export const EXTRA_PLOT_POSITIONS: [number, number, number][] = [
  [-13.5, 0, -7],
  [13.5, 0, -7],
];

export const EXTRA_PLOT_COSTS = [1500, 3000] as const;

export type TreatProductKey = 'SkyJam' | 'StarCake';

export const TREAT_PRODUCTS: Record<TreatProductKey, { label: string; description: string }> = {
  SkyJam: { label: 'Sky Jam', description: 'Sweet sky-fruit preserve worth 2.5x on delivery.' },
  StarCake: { label: 'Star Cake', description: 'Fluffy baked cloud cake worth 2.5x on delivery.' },
};

export const CART_CAPACITY = 6;
export const JUICER_MULTIPLIER = 2.5;
export const DELIVERY_BONUS_MULTIPLIER = 1.5;
export const REBIRTH_COST = 1_000_000;
export const REBIRTH_MULTIPLIER_PER_LEVEL = 0.25;

// ── Combat Skills, Celestial Blade & East Boss Citadel ───────────────────────
export type CombatSkillKey = 'slash' | 'starfall' | 'dash';

export interface CombatSkillConfig {
  key: CombatSkillKey;
  hotkey: 'Q' | 'R' | 'C';
  name: string;
  cooldown: number;
  damageMult: number;
  staggerSeconds: number;
  shieldDuration?: number;
  description: string;
  color: string;
}

export const COMBAT_SKILLS: Record<CombatSkillKey, CombatSkillConfig> = {
  slash: {
    key: 'slash',
    hotkey: 'Q',
    name: 'Crescent Slash',
    cooldown: 4.5,
    damageMult: 2.6,
    staggerSeconds: 0.75,
    description: 'Sweeping crescent wave for 2.6x Blade DMG & brief stagger.',
    color: '#38bdf8',
  },
  starfall: {
    key: 'starfall',
    hotkey: 'R',
    name: 'Celestial Starfall',
    cooldown: 10.0,
    damageMult: 4.2,
    staggerSeconds: 1.1,
    description: 'Calls 3 sky meteors for 4.2x Blade DMG.',
    color: '#f59e0b',
  },
  dash: {
    key: 'dash',
    hotkey: 'C',
    name: 'Aegis Sky Dash',
    cooldown: 6.0,
    damageMult: 0,
    staggerSeconds: 0,
    shieldDuration: 1.8,
    description: '1.8s Aegis Barrier blocking all Boss AoE attacks.',
    color: '#2dd4bf',
  },
};

export interface BladeTierConfig {
  name: string;
  cost: number;
  damage: number;
}

export const BLADE_TIERS: BladeTierConfig[] = [
  { name: 'Sky Iron', cost: 0, damage: 22 },
  { name: 'Azure Steel', cost: 220, damage: 38 },
  { name: 'Sapphire Edge', cost: 680, damage: 64 },
  { name: 'Dragonic Blade', cost: 1800, damage: 108 },
  { name: 'Celestial Omega', cost: 4800, damage: 175 },
];

export interface BossConfig {
  id: string;
  name: string;
  rarity: 'Rare' | 'Epic' | 'Mythic';
  maxHp: number;
  attackDamage: number;
  coinReward: number;
  gemReward: number;
  bodyColor: string;
  coreColor: string;
}

export const BOSS_ORDER = ['crystal_golem', 'ignis_wyrm', 'void_overlord'] as const;

export const BOSSES: Record<string, BossConfig> = {
  crystal_golem: {
    id: 'crystal_golem',
    name: 'Elder Crystal Golem',
    rarity: 'Rare',
    maxHp: 1200,
    attackDamage: 24,
    coinReward: 850,
    gemReward: 15,
    bodyColor: '#48566a',
    coreColor: '#56e4ff',
  },
  ignis_wyrm: {
    id: 'ignis_wyrm',
    name: 'Ignis Sky Wyrm',
    rarity: 'Epic',
    maxHp: 2400,
    attackDamage: 32,
    coinReward: 1800,
    gemReward: 28,
    bodyColor: '#b43428',
    coreColor: '#ffb444',
  },
  void_overlord: {
    id: 'void_overlord',
    name: 'Void Aether Overlord',
    rarity: 'Mythic',
    maxHp: 4200,
    attackDamage: 40,
    coinReward: 3600,
    gemReward: 50,
    bodyColor: '#36265a',
    coreColor: '#c878ff',
  },
};

export const BOSS_ARENA_CENTER: [number, number, number] = [49, 0, -24];
export const BOSS_ARENA_HALF_SIZE = 14;
export const BOSS_BRIDGE_BOUNDS = { minX: 24, maxX: 36, minZ: -20, maxZ: -14 };

