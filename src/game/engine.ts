import {
  BLADE_TIERS,
  BOSS_ARENA_CENTER,
  BOSS_ORDER,
  BOSSES,
  CART_CAPACITY,
  COMBAT_SKILLS,
  COMBO_DECAY_SECONDS,
  COMBO_TIERS,
  COMBO_WINDOW_SECONDS,
  CONSUMABLES,
  CROP_MAP,
  CROPS,
  DELIVERY_BONUS_MULTIPLIER,
  EXTRA_PLOT_COSTS,
  EXTRA_PLOT_POSITIONS,
  JUICER_MULTIPLIER,
  LAND_SLOTS,
  MUTATION_MULTIPLIERS,
  PETS,
  PLOT_POSITIONS,
  REBIRTH_COST,
  REBIRTH_MULTIPLIER_PER_LEVEL,
  SHOP_RESTOCK_SECONDS,
  TOOLS,
  TREAT_PRODUCTS,
  WEATHER_SHOP,
  type CombatSkillKey,
  type MutationType,
  type TreatProductKey,
  type WeatherType,
} from './config';

export interface PlotState {
  id: number;
  position: [number, number, number];
  crop: string | null;
  growth: number; // 0..1
  watered: boolean;
  mutation: MutationType;
}

export interface TradeSessionState {
  active: boolean;
  partnerName: string;
  myOffer: number;
  partnerOffer: number;
  myConfirmed: boolean;
  partnerConfirmed: boolean;
}

export interface PlayerBuffs {
  doublePayoutUntil: number;
  luckBoostUntil: number;
  harvestFeverUntil: number;
}

export interface BossTelegraphState {
  kind: 'slam' | 'eruption' | 'nova';
  label: string;
  x: number;
  z: number;
  radius: number;
  startedAt: number;
  firesAt: number;
  spots?: Array<[number, number]>;
}

export interface BossRuntimeState {
  active: boolean;
  id: string;
  hp: number;
  maxHp: number;
  x: number;
  z: number;
  yaw: number;
  phase2: boolean;
  respawnIn: number;
  orderIdx: number;
  attackCycle: number;
  nextAttackAt: number;
  telegraph: BossTelegraphState | null;
  stunnedUntil: number;
  lastStrikeAt: number;
  lastHitAt: number;
  lastSlamAt: number;
  lastPetBoltAt: number;
  lastSkillSeq: number;
  lastSkillKind: 'basic' | CombatSkillKey | null;
  lastSkillX: number;
  lastSkillZ: number;
}

export interface GameState {
  elapsed: number;
  coins: number;
  gems: number;
  totalHarvests: number;
  rebirths: number;
  toolLevel: number;
  basketLevel: number;
  bladeLevel: number;
  playerHp: number;
  playerMaxHp: number;
  shieldUntil: number;
  playerHurtAt: number;
  playerRespawnSeq: number;
  bossKills: number;
  skillCooldowns: Record<CombatSkillKey, number>;
  boss: BossRuntimeState;
  unlockedExtraPlots: number;
  selectedSeed: string;
  seedInventory: Record<string, number>;
  crates: Record<string, number>; // raw crop name or "SkyJam_<crop>" / "StarCake_<crop>"
  cartItems: string[];
  cartDelivering: boolean;
  cartProgress: number; // 0 at island -> 1 at Cloud Market
  firstHarvestCompleted: boolean;
  weatherTickets: Record<string, number>;
  pets: Record<string, boolean>;
  activePet: string | null;
  ownedLand: string[];
  plots: PlotState[];
  shopStock: Record<string, number>;
  nextRestockIn: number;
  comboHits: number;
  comboMultiplier: number;
  comboLastBumpAt: number;
  weatherType: WeatherType;
  weatherRemaining: number;
  buffs: PlayerBuffs;
  consumableCooldowns: Record<string, number>;
  trade: TradeSessionState;
  partnerCoins: number;
  fireworksBurstAt: number;
  lastEvent: { text: string; kind: 'Info' | 'Success' | 'Warning'; seq: number } | null;
}

export function createSeededRng(seed = 1337): () => number {
  let s = seed >>> 0;
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

export function generateShopStock(rng: () => number = Math.random): Record<string, number> {
  const stock: Record<string, number> = {};
  for (const crop of CROPS) {
    if (crop.tier === 'Common') {
      stock[crop.name] = 12;
    } else if (crop.tier === 'Uncommon') {
      stock[crop.name] = 8;
    } else if (crop.tier === 'Rare') {
      stock[crop.name] = rng() < 0.65 ? Math.max(1, Math.ceil(rng() * 5)) : 0;
    } else if (crop.tier === 'Epic') {
      stock[crop.name] = rng() < 0.4 ? Math.max(1, Math.ceil(rng() * 3)) : 0;
    } else {
      stock[crop.name] = rng() < 0.2 ? Math.max(1, Math.ceil(rng() * 2)) : 0;
    }
  }
  return stock;
}

function makeBossState(bossId: string, orderIdx: number, elapsed = 0): BossRuntimeState {
  const cfg = BOSSES[bossId] ?? BOSSES.crystal_golem;
  return {
    active: true,
    id: cfg.id,
    hp: cfg.maxHp,
    maxHp: cfg.maxHp,
    x: BOSS_ARENA_CENTER[0],
    z: BOSS_ARENA_CENTER[2],
    yaw: -Math.PI / 2,
    phase2: false,
    respawnIn: 0,
    orderIdx,
    attackCycle: 0,
    nextAttackAt: elapsed + 3.2,
    telegraph: null,
    stunnedUntil: -99,
    lastStrikeAt: -99,
    lastHitAt: -99,
    lastSlamAt: -99,
    lastPetBoltAt: elapsed,
    lastSkillSeq: 0,
    lastSkillKind: null,
    lastSkillX: BOSS_ARENA_CENTER[0],
    lastSkillZ: BOSS_ARENA_CENTER[2],
  };
}

export function createInitialGameState(rng: () => number = createSeededRng()): GameState {
  const plots: PlotState[] = PLOT_POSITIONS.map((pos, idx) => ({
    id: idx + 1,
    position: pos,
    crop: null,
    growth: 0,
    watered: false,
    mutation: 'Normal',
  }));

  return {
    elapsed: 0,
    coins: 50,
    gems: 0,
    totalHarvests: 0,
    rebirths: 0,
    toolLevel: 1,
    basketLevel: 1,
    bladeLevel: 1,
    playerHp: 100,
    playerMaxHp: 100,
    shieldUntil: 0,
    playerHurtAt: -99,
    playerRespawnSeq: 0,
    bossKills: 0,
    skillCooldowns: { slash: 0, starfall: 0, dash: 0 },
    boss: makeBossState('crystal_golem', 0, 0),
    unlockedExtraPlots: 0,
    selectedSeed: 'Sunberry',
    seedInventory: { Sunberry: 1 },
    crates: {},
    cartItems: [],
    cartDelivering: false,
    cartProgress: 0,
    firstHarvestCompleted: false,
    weatherTickets: {},
    pets: {},
    activePet: null,
    ownedLand: [],
    plots,
    shopStock: generateShopStock(rng),
    nextRestockIn: SHOP_RESTOCK_SECONDS,
    comboHits: 0,
    comboMultiplier: 1,
    comboLastBumpAt: -999,
    weatherType: 'None',
    weatherRemaining: 0,
    buffs: {
      doublePayoutUntil: 0,
      luckBoostUntil: 0,
      harvestFeverUntil: 0,
    },
    consumableCooldowns: {},
    trade: {
      active: false,
      partnerName: 'Maya (Co-Op)',
      myOffer: 0,
      partnerOffer: 0,
      myConfirmed: false,
      partnerConfirmed: false,
    },
    partnerCoins: 450,
    fireworksBurstAt: -99,
    lastEvent: null,
  };
}

function pushEvent(state: GameState, text: string, kind: 'Info' | 'Success' | 'Warning'): GameState {
  const seq = (state.lastEvent?.seq ?? 0) + 1;
  return { ...state, lastEvent: { text, kind, seq } };
}

export function bumpCombo(state: GameState): GameState {
  const withinWindow = state.elapsed - state.comboLastBumpAt <= COMBO_WINDOW_SECONDS;
  const comboHits = withinWindow ? Math.min(state.comboHits + 1, COMBO_TIERS.length) : 1;
  const comboMultiplier = COMBO_TIERS[comboHits - 1] ?? 1;
  return {
    ...state,
    comboHits,
    comboMultiplier,
    comboLastBumpAt: state.elapsed,
  };
}

export function getWeatherGrowthBoost(weatherType: WeatherType): number {
  const item = WEATHER_SHOP.find((w) => w.key === weatherType);
  return item ? item.boost : 1;
}

export function getPayoutMultiplier(state: GameState): number {
  let mult = 1 + state.rebirths * REBIRTH_MULTIPLIER_PER_LEVEL;
  if (state.buffs.doublePayoutUntil > state.elapsed) mult *= 2;
  if (state.buffs.harvestFeverUntil > state.elapsed) mult *= 3;
  return mult;
}

export function getCrateCount(crates: Record<string, number>): number {
  return Object.values(crates).reduce((acc, n) => acc + n, 0);
}

export function isTreatCrate(crateKey: string): boolean {
  return crateKey.startsWith('SkyJam_') || crateKey.startsWith('StarCake_');
}

export function formatCrateLabel(crateKey: string): string {
  if (crateKey.startsWith('SkyJam_')) return `Sky Jam (${crateKey.slice('SkyJam_'.length)})`;
  if (crateKey.startsWith('StarCake_')) return `Star Cake (${crateKey.slice('StarCake_'.length)})`;
  return crateKey;
}

export function getCrateValue(crateKey: string): number {
  for (const prefix of ['SkyJam_', 'StarCake_'] as const) {
    if (crateKey.startsWith(prefix)) {
      const cropName = crateKey.slice(prefix.length);
      const crop = CROP_MAP[cropName];
      return crop ? Math.round(crop.sellValue * JUICER_MULTIPLIER) : 0;
    }
  }
  const crop = CROP_MAP[crateKey];
  return crop ? crop.sellValue : 0;
}

export function buySeed(state: GameState, cropName: string): GameState {
  const crop = CROP_MAP[cropName];
  if (!crop) return pushEvent(state, 'Seed not found.', 'Warning');
  const stock = state.shopStock[cropName] ?? 0;
  if (stock <= 0) return pushEvent(state, `${cropName} is out of stock until restock.`, 'Warning');
  if (state.coins < crop.seedCost) {
    return pushEvent(state, `Need ${crop.seedCost} coins for ${cropName}.`, 'Warning');
  }
  return pushEvent(
    {
      ...state,
      coins: state.coins - crop.seedCost,
      selectedSeed: cropName,
      seedInventory: {
        ...state.seedInventory,
        [cropName]: (state.seedInventory[cropName] ?? 0) + 1,
      },
      shopStock: {
        ...state.shopStock,
        [cropName]: stock - 1,
      },
    },
    `Bought ${cropName} seed (-${crop.seedCost}c)`,
    'Success',
  );
}

export function plantSeed(state: GameState, plotId: number, seedOverride?: string): GameState {
  const cropName = seedOverride ?? state.selectedSeed;
  const count = state.seedInventory[cropName] ?? 0;
  if (count <= 0) {
    return pushEvent(state, `No ${cropName} seeds left — buy one in Seed Shop!`, 'Warning');
  }
  const plot = state.plots.find((p) => p.id === plotId);
  if (!plot) return state;
  if (plot.crop !== null) {
    return pushEvent(state, `Plot ${plotId} already has ${plot.crop}.`, 'Warning');
  }

  const nextInv = { ...state.seedInventory };
  if (count - 1 <= 0) {
    delete nextInv[cropName];
  } else {
    nextInv[cropName] = count - 1;
  }

  const nextPlots = state.plots.map((p) =>
    p.id === plotId
      ? { ...p, crop: cropName, growth: 0, watered: false, mutation: 'Normal' as MutationType }
      : p,
  );

  return pushEvent(
    {
      ...state,
      seedInventory: nextInv,
      plots: nextPlots,
    },
    `Planted ${cropName} in Plot ${plotId}!`,
    'Success',
  );
}

export function waterPlot(state: GameState, plotId: number): GameState {
  const target = state.plots.find((p) => p.id === plotId);
  if (!target || !target.crop) {
    return pushEvent(state, `Plant a seed in Plot ${plotId} first.`, 'Warning');
  }
  if (target.growth >= 1) {
    return pushEvent(state, `Plot ${plotId} is already mature — harvest it!`, 'Info');
  }

  // Watering can level 2+ splashes neighboring plots
  const splashRadius = state.toolLevel >= 3 ? 16 : state.toolLevel >= 2 ? 9 : 1;
  const nextPlots = state.plots.map((p) => {
    if (!p.crop || p.growth >= 1) return p;
    const dx = p.position[0] - target.position[0];
    const dz = p.position[2] - target.position[2];
    const dist = Math.hypot(dx, dz);
    if (p.id === plotId || dist <= splashRadius) {
      const remaining = 1 - p.growth;
      const boost = p.watered ? 0.25 : remaining * 0.5;
      return {
        ...p,
        watered: true,
        growth: Math.min(1, p.growth + Math.max(0.18, boost)),
      };
    }
    return p;
  });

  const comboed = bumpCombo({ ...state, plots: nextPlots });
  return pushEvent(comboed, `Watered Plot ${plotId}! (x${comboed.comboMultiplier})`, 'Info');
}

export function harvestPlot(
  state: GameState,
  plotId: number,
  rng: () => number = Math.random,
): GameState {
  const target = state.plots.find((p) => p.id === plotId);
  if (!target || !target.crop) return state;
  if (target.growth < 1) {
    return pushEvent(state, `${target.crop} is still growing (${Math.round(target.growth * 100)}%).`, 'Warning');
  }

  const basketRadius = state.basketLevel >= 2 ? 9.5 : 1;
  let harvestedCount = 0;
  let coinsEarned = 0;
  let gemsEarned = 0;
  const nextCrates = { ...state.crates };
  const luckBonus = state.buffs.luckBoostUntil > state.elapsed ? 0.2 : 0;

  const nextPlots = state.plots.map((p) => {
    if (!p.crop || p.growth < 1) return p;
    const dist = Math.hypot(p.position[0] - target.position[0], p.position[2] - target.position[2]);
    if (p.id !== plotId && dist > basketRadius) return p;

    const crop = CROP_MAP[p.crop];
    if (!crop) return p;

    let mutation: MutationType = p.mutation;
    if (mutation === 'Normal') {
      const roll = rng();
      if (roll < 0.04 + luckBonus * 0.4) mutation = 'Galaxy';
      else if (roll < 0.16 + luckBonus) mutation = 'Golden';
    }

    const mutMult = MUTATION_MULTIPLIERS[mutation];
    const payout = Math.round(crop.sellValue * mutMult * state.comboMultiplier * getPayoutMultiplier(state));
    coinsEarned += payout;
    gemsEarned += mutation === 'Galaxy' ? 3 : mutation === 'Golden' ? 2 : 1;
    harvestedCount += 1;
    nextCrates[p.crop] = (nextCrates[p.crop] ?? 0) + 1;

    return {
      ...p,
      crop: null,
      growth: 0,
      watered: false,
      mutation: 'Normal' as MutationType,
    };
  });

  if (harvestedCount === 0) return state;

  const comboed = bumpCombo({
    ...state,
    coins: state.coins + coinsEarned,
    gems: state.gems + gemsEarned,
    totalHarvests: state.totalHarvests + harvestedCount,
    firstHarvestCompleted: true,
    crates: nextCrates,
    plots: nextPlots,
  });

  return pushEvent(
    comboed,
    `Harvested ${harvestedCount} crop${harvestedCount > 1 ? 's' : ''}: +${coinsEarned}c & +${gemsEarned} gems!`,
    'Success',
  );
}

export function processAtJuicer(state: GameState, product: TreatProductKey = 'SkyJam'): GameState {
  const rawEntry = Object.entries(state.crates).find(
    ([k, v]) => v > 0 && !isTreatCrate(k) && CROP_MAP[k] !== undefined,
  );
  if (!rawEntry) {
    return pushEvent(state, 'Harvest a crop crate first before using the Sky Juicer.', 'Warning');
  }
  const [cropName, count] = rawEntry;
  const nextCrates = { ...state.crates };
  if (count - 1 <= 0) delete nextCrates[cropName];
  else nextCrates[cropName] = count - 1;

  const treatKey = `${product}_${cropName}`;
  nextCrates[treatKey] = (nextCrates[treatKey] ?? 0) + 1;
  const label = TREAT_PRODUCTS[product].label;

  return pushEvent(
    { ...state, crates: nextCrates },
    `Sky Juicer crafted ${label} (${cropName}, 2.5x delivery value)!`,
    'Success',
  );
}

export function loadCart(state: GameState): GameState {
  if (state.cartDelivering) {
    return pushEvent(state, 'Cart is currently delivering to Cloud Market!', 'Info');
  }
  if (state.cartItems.length >= CART_CAPACITY) {
    return pushEvent(state, 'Delivery Cart is full (6/6) — drive to Cloud Market!', 'Warning');
  }
  // Prefer higher-value Sky Jam / Star Cake crates first
  const keys = Object.keys(state.crates).filter((k) => (state.crates[k] ?? 0) > 0);
  if (keys.length === 0) {
    return pushEvent(state, 'No crates to load! Harvest crops first.', 'Warning');
  }
  keys.sort((a, b) => getCrateValue(b) - getCrateValue(a));
  const chosen = keys[0];
  const nextCrates = { ...state.crates };
  if (nextCrates[chosen] - 1 <= 0) delete nextCrates[chosen];
  else nextCrates[chosen] -= 1;

  const comboed = bumpCombo({
    ...state,
    crates: nextCrates,
    cartItems: [...state.cartItems, chosen],
  });

  return pushEvent(
    comboed,
    `Loaded ${formatCrateLabel(chosen)} (${comboed.cartItems.length}/${CART_CAPACITY})`,
    'Info',
  );
}

export function startCartDelivery(state: GameState): GameState {
  if (state.cartDelivering) return state;
  if (state.cartItems.length === 0) {
    // Auto-load any available crates if player clicks Deliver directly
    const totalAvailable = getCrateCount(state.crates);
    if (totalAvailable === 0) {
      return pushEvent(state, 'Load at least 1 crate before delivering to Cloud Market.', 'Warning');
    }
    let next = state;
    while (next.cartItems.length < CART_CAPACITY && getCrateCount(next.crates) > 0) {
      next = loadCart(next);
    }
    return { ...next, cartDelivering: true, cartProgress: 0 };
  }
  return { ...state, cartDelivering: true, cartProgress: 0 };
}

export function completeCartDelivery(state: GameState): GameState {
  if (state.cartItems.length === 0) {
    return { ...state, cartDelivering: false, cartProgress: 0 };
  }
  const baseTotal = state.cartItems.reduce((sum, key) => sum + getCrateValue(key), 0);
  const payout = Math.round(
    baseTotal * DELIVERY_BONUS_MULTIPLIER * state.comboMultiplier * getPayoutMultiplier(state),
  );
  const gemsEarned = state.cartItems.length;
  const comboed = bumpCombo({
    ...state,
    coins: state.coins + payout,
    gems: state.gems + gemsEarned,
    cartItems: [],
    cartDelivering: false,
    cartProgress: 0,
    fireworksBurstAt: state.elapsed,
  });
  return pushEvent(
    comboed,
    `Cloud Market Delivery: +${payout} coins & +${gemsEarned} gems! (x${comboed.comboMultiplier})`,
    'Success',
  );
}

export function upgradeTool(state: GameState, kind: 'wateringCan' | 'harvestBasket'): GameState {
  const tool = TOOLS[kind];
  const currentLevel = kind === 'wateringCan' ? state.toolLevel : state.basketLevel;
  const nextTier = tool.tiers[currentLevel]; // 1-indexed level -> next tier index
  if (!nextTier) {
    return pushEvent(state, `${tool.name} is already max tier!`, 'Info');
  }
  if (state.coins < nextTier.cost) {
    return pushEvent(state, `Need ${nextTier.cost}c for ${nextTier.name} ${tool.name}.`, 'Warning');
  }
  return pushEvent(
    {
      ...state,
      coins: state.coins - nextTier.cost,
      toolLevel: kind === 'wateringCan' ? currentLevel + 1 : state.toolLevel,
      basketLevel: kind === 'harvestBasket' ? currentLevel + 1 : state.basketLevel,
    },
    `Upgraded ${tool.name} to ${nextTier.name}!`,
    'Success',
  );
}

export function buyExtraPlot(state: GameState): GameState {
  const idx = state.unlockedExtraPlots;
  if (idx >= EXTRA_PLOT_POSITIONS.length) {
    return pushEvent(state, 'All 8 greenhouse plots are already unlocked!', 'Info');
  }
  const cost = EXTRA_PLOT_COSTS[idx];
  if (state.coins < cost) {
    return pushEvent(state, `Need ${cost}c to unlock Plot ${PLOT_POSITIONS.length + idx + 1}.`, 'Warning');
  }
  const newPlot: PlotState = {
    id: state.plots.length + 1,
    position: EXTRA_PLOT_POSITIONS[idx],
    crop: null,
    growth: 0,
    watered: false,
    mutation: 'Normal',
  };
  return pushEvent(
    {
      ...state,
      coins: state.coins - cost,
      unlockedExtraPlots: idx + 1,
      plots: [...state.plots, newPlot],
    },
    `Unlocked Extra Garden Plot ${newPlot.id}!`,
    'Success',
  );
}

export function rebirthPlayer(state: GameState): GameState {
  if (state.coins < REBIRTH_COST) {
    return pushEvent(state, `Need ${REBIRTH_COST.toLocaleString()}c for Sky Ascension.`, 'Warning');
  }
  const nextRebirths = state.rebirths + 1;
  const nextMult = (1 + nextRebirths * REBIRTH_MULTIPLIER_PER_LEVEL).toFixed(2);
  return pushEvent(
    {
      ...state,
      coins: state.coins - REBIRTH_COST,
      rebirths: nextRebirths,
    },
    `Sky Ascension #${nextRebirths}! Permanent payout multiplier is now ×${nextMult}.`,
    'Success',
  );
}

export function buyWeatherTicket(state: GameState, key: string): GameState {
  const item = WEATHER_SHOP.find((w) => w.key === key);
  if (!item) return state;
  if (state.coins < item.cost) {
    return pushEvent(state, `Need ${item.cost}c for ${item.label}.`, 'Warning');
  }
  return pushEvent(
    {
      ...state,
      coins: state.coins - item.cost,
      weatherTickets: {
        ...state.weatherTickets,
        [key]: (state.weatherTickets[key] ?? 0) + 1,
      },
    },
    `Bought ${item.label} ticket! Click Activate to trigger.`,
    'Success',
  );
}

export function activateWeatherTicket(
  state: GameState,
  key: string,
  rng: () => number = Math.random,
): GameState {
  const item = WEATHER_SHOP.find((w) => w.key === key);
  if (!item) return state;
  const held = state.weatherTickets[key] ?? 0;
  if (held <= 0) {
    return pushEvent(state, `No ${item.label} tickets held — buy one first.`, 'Warning');
  }
  const nextTickets = { ...state.weatherTickets, [key]: held - 1 };
  const isRain =
    item.key === 'BubbleRain' ||
    item.key === 'DoubleRain' ||
    item.key === 'RainbowRain' ||
    item.key === 'GalaxyRain' ||
    item.key === 'CosmicStorm';
  const isStar =
    item.key === 'Starfall' ||
    item.key === 'GoldenStarfall' ||
    item.key === 'CosmicStorm';

  const waterBoost = item.key === 'DoubleRain' || item.key === 'CosmicStorm' ? 0.8 : 0.5;
  const galaxyChance = item.key === 'GoldenStarfall' || item.key === 'CosmicStorm' ? 0.25 : 0.1;
  const goldenChance = item.key === 'GoldenStarfall' || item.key === 'CosmicStorm' ? 0.55 : 0.4;

  const nextPlots = state.plots.map((p) => {
    let next = p;
    if (isRain && next.crop && next.growth < 1) {
      next = { ...next, watered: true, growth: Math.min(1, next.growth + waterBoost) };
    }
    if (isStar && next.crop && next.growth >= 1 && next.mutation === 'Normal') {
      const roll = rng();
      const mutation: MutationType =
        roll < galaxyChance ? 'Galaxy' : roll < galaxyChance + goldenChance ? 'Golden' : 'Normal';
      next = { ...next, mutation };
    }
    return next;
  });

  return pushEvent(
    {
      ...state,
      weatherTickets: nextTickets,
      weatherType: item.key,
      weatherRemaining: item.duration,
      plots: nextPlots,
    },
    `${item.label} activated across the sky island!`,
    'Success',
  );
}

export function useConsumable(state: GameState, key: string): GameState {
  const item = CONSUMABLES.find((c) => c.key === key);
  if (!item) return state;
  const cdUntil = state.consumableCooldowns[key] ?? 0;
  if (cdUntil > state.elapsed) {
    return pushEvent(state, `Wait ${Math.ceil(cdUntil - state.elapsed)}s before using ${item.label}.`, 'Warning');
  }
  if (state.coins < item.cost) {
    return pushEvent(state, `Need ${item.cost}c for ${item.label}.`, 'Warning');
  }

  let nextPlots = state.plots;
  const nextBuffs = { ...state.buffs };

  if (item.effect === 'instantGrow') {
    nextPlots = state.plots.map((p) => (p.crop ? { ...p, growth: 1, watered: true } : p));
  } else if (item.effect === 'superWater') {
    nextPlots = state.plots.map((p) =>
      p.crop && p.growth < 1 ? { ...p, watered: true, growth: Math.min(1, p.growth + 0.8) } : p,
    );
  } else if (item.effect === 'doublePayout') {
    nextBuffs.doublePayoutUntil = state.elapsed + item.duration;
  } else if (item.effect === 'luckBoost') {
    nextBuffs.luckBoostUntil = state.elapsed + item.duration;
  } else if (item.effect === 'harvestFever') {
    nextBuffs.harvestFeverUntil = state.elapsed + item.duration;
  }

  return pushEvent(
    {
      ...state,
      coins: state.coins - item.cost,
      plots: nextPlots,
      buffs: nextBuffs,
      consumableCooldowns: {
        ...state.consumableCooldowns,
        [key]: state.elapsed + item.cooldownSeconds,
      },
    },
    `${item.label} activated!`,
    'Success',
  );
}

export function buyPet(state: GameState, petKey: string): GameState {
  const pet = PETS.find((p) => p.key === petKey);
  if (!pet) return state;
  if (state.pets[petKey]) {
    return pushEvent({ ...state, activePet: petKey }, `Summoned ${pet.name}!`, 'Info');
  }
  if (state.coins < pet.cost) {
    return pushEvent(state, `Need ${pet.cost}c for ${pet.name}.`, 'Warning');
  }
  return pushEvent(
    {
      ...state,
      coins: state.coins - pet.cost,
      pets: { ...state.pets, [petKey]: true },
      activePet: petKey,
    },
    `${pet.name} joined you and is flying overhead!`,
    'Success',
  );
}

export function togglePet(state: GameState, petKey?: string): GameState {
  if (petKey) {
    if (!state.pets[petKey]) return state;
    const nextActive = state.activePet === petKey ? null : petKey;
    return pushEvent(
      { ...state, activePet: nextActive },
      nextActive ? `Summoned ${PETS.find((p) => p.key === nextActive)?.name ?? nextActive}` : 'Pet dismissed.',
      'Info',
    );
  }
  const ownedKeys = Object.keys(state.pets).filter((k) => state.pets[k]);
  if (ownedKeys.length === 0) return state;
  const nextActive = state.activePet ? null : ownedKeys[0];
  return pushEvent(
    { ...state, activePet: nextActive },
    nextActive ? 'Summoned flying pet!' : 'Pet dismissed.',
    'Info',
  );
}

export function buyLand(state: GameState, slotId: string): GameState {
  const slot = LAND_SLOTS.find((s) => s.id === slotId);
  if (!slot) return state;
  if (state.ownedLand.includes(slotId)) {
    return pushEvent(state, `${slot.label} is already unlocked.`, 'Info');
  }
  if (state.coins < slot.price) {
    return pushEvent(state, `Need ${slot.price}c for ${slot.label}.`, 'Warning');
  }
  return pushEvent(
    {
      ...state,
      coins: state.coins - slot.price,
      ownedLand: [...state.ownedLand, slotId],
    },
    `Unlocked ${slot.label}! Sky island expanded!`,
    'Success',
  );
}

// Fixed symmetric mutual-confirmation trade state machine
export function startTrade(state: GameState): GameState {
  if (state.trade.active) return state;
  return pushEvent(
    {
      ...state,
      trade: {
        active: true,
        partnerName: 'Maya (Co-Op)',
        myOffer: 0,
        partnerOffer: 0,
        myConfirmed: false,
        partnerConfirmed: false,
      },
    },
    'Trade session opened with Maya!',
    'Info',
  );
}

export function setTradeOffer(state: GameState, amount: number): GameState {
  if (!state.trade.active) return state;
  const clamped = Math.max(0, Math.min(state.coins, Math.floor(amount)));
  // Co-op partner Maya matches a friendly tip when you offer coins (or offers 50c if 0)
  const partnerSuggested = clamped > 0 ? Math.min(state.partnerCoins, Math.round(clamped * 1.1) + 25) : 0;
  return {
    ...state,
    trade: {
      ...state.trade,
      myOffer: clamped,
      partnerOffer: partnerSuggested,
      myConfirmed: false,
      partnerConfirmed: false,
    },
  };
}

export function confirmTrade(state: GameState): GameState {
  if (!state.trade.active) return state;
  const myOffer = state.trade.myOffer;
  const partnerOffer = state.trade.partnerOffer;

  if (!state.trade.myConfirmed) {
    // First click marks player confirmed; partner confirms as well if offers are valid
    if (!state.trade.partnerConfirmed) {
      return pushEvent(
        {
          ...state,
          trade: {
            ...state.trade,
            myConfirmed: true,
            partnerConfirmed: true,
          },
        },
        'Both traders confirmed! Click Finalize Swap to complete.',
        'Info',
      );
    }
  }

  if (myOffer > state.coins || partnerOffer > state.partnerCoins) {
    return pushEvent(
      {
        ...state,
        trade: { ...state.trade, myConfirmed: false, partnerConfirmed: false },
      },
      'Balance changed — adjust offer and reconfirm.',
      'Warning',
    );
  }

  const nextCoins = state.coins - myOffer + partnerOffer;
  const nextPartnerCoins = state.partnerCoins - partnerOffer + myOffer;

  return pushEvent(
    {
      ...state,
      coins: nextCoins,
      partnerCoins: nextPartnerCoins,
      trade: {
        ...state.trade,
        active: false,
        myOffer: 0,
        partnerOffer: 0,
        myConfirmed: false,
        partnerConfirmed: false,
      },
    },
    `Trade complete! Gave ${myOffer}c, received ${partnerOffer}c.`,
    'Success',
  );
}

export function cancelTrade(state: GameState): GameState {
  if (!state.trade.active) return state;
  return pushEvent(
    {
      ...state,
      trade: {
        ...state.trade,
        active: false,
        myOffer: 0,
        partnerOffer: 0,
        myConfirmed: false,
        partnerConfirmed: false,
      },
    },
    'Trade cancelled.',
    'Info',
  );
}

export function getBladeDamage(bladeLevel: number): number {
  const tier = BLADE_TIERS[Math.max(0, Math.min(BLADE_TIERS.length - 1, bladeLevel - 1))];
  return tier ? tier.damage : 22;
}

export function upgradeBlade(state: GameState): GameState {
  const nextTier = BLADE_TIERS[state.bladeLevel];
  if (!nextTier) {
    return pushEvent(state, 'Celestial Blade is already max tier!', 'Info');
  }
  if (state.coins < nextTier.cost) {
    return pushEvent(state, `Need ${nextTier.cost}c for ${nextTier.name}.`, 'Warning');
  }
  return pushEvent(
    {
      ...state,
      coins: state.coins - nextTier.cost,
      bladeLevel: state.bladeLevel + 1,
    },
    `Forged ${nextTier.name} (${nextTier.damage} Base DMG)!`,
    'Success',
  );
}

export function summonBoss(state: GameState, bossId: string): GameState {
  const cfg = BOSSES[bossId];
  if (!cfg) return state;
  if (state.boss.active) {
    return pushEvent(state, `${BOSSES[state.boss.id]?.name ?? 'Boss'} is already in the Citadel!`, 'Info');
  }
  const orderIdx = Math.max(0, BOSS_ORDER.indexOf(bossId as (typeof BOSS_ORDER)[number]));
  return pushEvent(
    {
      ...state,
      boss: makeBossState(bossId, orderIdx, state.elapsed),
    },
    `${cfg.name} awakened in the East Boss Citadel!`,
    'Warning',
  );
}

function applyBossDamage(
  state: GameState,
  dmg: number,
  skillKind: 'basic' | CombatSkillKey,
  staggerSec: number,
  vfxX: number,
  vfxZ: number,
): GameState {
  if (!state.boss.active || dmg <= 0) return state;
  const cfg = BOSSES[state.boss.id] ?? BOSSES.crystal_golem;
  const nextHp = Math.max(0, state.boss.hp - dmg);
  const nextSeq = state.boss.lastSkillSeq + 1;

  if (nextHp <= 0) {
    const mult = getPayoutMultiplier(state);
    const coins = Math.round(cfg.coinReward * mult);
    const gems = cfg.gemReward;
    const nextOrder = (state.boss.orderIdx + 1) % BOSS_ORDER.length;
    const nextState: GameState = {
      ...state,
      coins: state.coins + coins,
      gems: state.gems + gems,
      bossKills: state.bossKills + 1,
      fireworksBurstAt: state.elapsed,
      boss: {
        ...state.boss,
        active: false,
        hp: 0,
        phase2: false,
        respawnIn: 10,
        orderIdx: nextOrder,
        telegraph: null,
        lastHitAt: state.elapsed,
        lastSkillSeq: nextSeq,
        lastSkillKind: skillKind,
        lastSkillX: vfxX,
        lastSkillZ: vfxZ,
      },
    };
    return pushEvent(nextState, `Defeated ${cfg.name}! +${coins}c & +${gems} Gems!`, 'Success');
  }

  const enteredPhase2 = !state.boss.phase2 && nextHp <= state.boss.maxHp * 0.5;
  const nextBoss: BossRuntimeState = {
    ...state.boss,
    hp: nextHp,
    phase2: state.boss.phase2 || enteredPhase2,
    stunnedUntil: staggerSec > 0 ? Math.max(state.boss.stunnedUntil, state.elapsed + staggerSec) : state.boss.stunnedUntil,
    lastHitAt: state.elapsed,
    lastSkillSeq: nextSeq,
    lastSkillKind: skillKind,
    lastSkillX: vfxX,
    lastSkillZ: vfxZ,
  };
  const withBoss = { ...state, boss: nextBoss };
  if (enteredPhase2) {
    return pushEvent(withBoss, `${cfg.name} entered PHASE 2 ENRAGE!`, 'Warning');
  }
  return withBoss;
}

export function attackBossBasic(
  state: GameState,
  playerPos?: [number, number],
  rng: () => number = Math.random,
): GameState {
  if (!state.boss.active) {
    return pushEvent(state, 'Citadel clear — Boss respawning soon or summon at the Altar!', 'Info');
  }
  if (state.elapsed - state.boss.lastStrikeAt < 0.35) {
    return state;
  }
  if (playerPos) {
    const dist = Math.hypot(playerPos[0] - state.boss.x, playerPos[1] - state.boss.z);
    if (dist > 14.5) {
      return pushEvent(state, 'Cross the East Bridge into Boss Citadel to strike!', 'Warning');
    }
  }
  const baseDmg = getBladeDamage(state.bladeLevel);
  const crit = rng() < 0.22;
  const dmg = Math.round(baseDmg * (crit ? 1.6 : 1.0));
  const stamped: GameState = {
    ...state,
    boss: { ...state.boss, lastStrikeAt: state.elapsed },
  };
  const hit = applyBossDamage(stamped, dmg, 'basic', 0, state.boss.x, state.boss.z);
  return crit && hit.boss.active
    ? pushEvent(hit, `CRITICAL Slash! -${dmg} HP`, 'Success')
    : hit;
}

export function useCombatSkill(
  state: GameState,
  skillKey: CombatSkillKey,
  playerPos?: [number, number],
): GameState {
  const skill = COMBAT_SKILLS[skillKey];
  if (!skill) return state;
  const cdUntil = state.skillCooldowns[skillKey] ?? 0;
  if (state.elapsed < cdUntil) {
    return pushEvent(
      state,
      `${skill.name} recharging (${(cdUntil - state.elapsed).toFixed(1)}s).`,
      'Warning',
    );
  }

  if (skillKey === 'dash') {
    const dur = skill.shieldDuration ?? 1.8;
    const vx = playerPos ? playerPos[0] : state.boss.x;
    const vz = playerPos ? playerPos[1] : state.boss.z;
    const nextState: GameState = {
      ...state,
      shieldUntil: state.elapsed + dur,
      skillCooldowns: { ...state.skillCooldowns, dash: state.elapsed + skill.cooldown },
      boss: {
        ...state.boss,
        lastSkillSeq: state.boss.lastSkillSeq + 1,
        lastSkillKind: 'dash',
        lastSkillX: vx,
        lastSkillZ: vz,
      },
    };
    return pushEvent(nextState, `Aegis Sky Dash! Barrier blocks Boss AoE (${dur.toFixed(1)}s).`, 'Info');
  }

  if (!state.boss.active) {
    return pushEvent(state, 'Summon a Boss at the East Citadel first!', 'Info');
  }
  if (playerPos) {
    const dist = Math.hypot(playerPos[0] - state.boss.x, playerPos[1] - state.boss.z);
    if (dist > 18.5) {
      return pushEvent(state, `Move closer to the Boss to cast ${skill.name}!`, 'Warning');
    }
  }

  const dmg = Math.round(getBladeDamage(state.bladeLevel) * skill.damageMult);
  const cooled: GameState = {
    ...state,
    skillCooldowns: { ...state.skillCooldowns, [skillKey]: state.elapsed + skill.cooldown },
    boss: { ...state.boss, lastStrikeAt: state.elapsed },
  };
  const struck = applyBossDamage(cooled, dmg, skillKey, skill.staggerSeconds, state.boss.x, state.boss.z);
  return struck.boss.active
    ? pushEvent(struck, `${skill.name}! -${dmg} HP`, 'Success')
    : struck;
}

export interface PlayerSimContext {
  x: number;
  y: number;
  z: number;
}

export function stepBossEncounter(
  state: GameState,
  dt: number,
  playerCtx?: PlayerSimContext,
  rng: () => number = Math.random,
): GameState {
  const b = state.boss;
  if (!b.active) {
    const nextRespawn = b.respawnIn - dt;
    if (nextRespawn <= 0) {
      const nextId = BOSS_ORDER[b.orderIdx % BOSS_ORDER.length];
      const spawned = makeBossState(nextId, b.orderIdx, state.elapsed);
      const cfg = BOSSES[nextId] ?? BOSSES.crystal_golem;
      return pushEvent(
        { ...state, boss: spawned },
        `${cfg.name} descended into the East Boss Citadel!`,
        'Warning',
      );
    }
    return {
      ...state,
      playerHp: Math.min(state.playerMaxHp, state.playerHp + dt * 5),
      boss: { ...b, respawnIn: nextRespawn },
    };
  }

  if (!playerCtx) {
    return state;
  }

  const distToArena = Math.hypot(playerCtx.x - BOSS_ARENA_CENTER[0], playerCtx.z - BOSS_ARENA_CENTER[2]);
  const inArena = distToArena <= 16.5;

  // Gentle HP regen outside active arena combat
  let nextHp = inArena ? state.playerHp : Math.min(state.playerMaxHp, state.playerHp + dt * 6);
  let hurtAt = state.playerHurtAt;
  let respawnSeq = state.playerRespawnSeq;
  let shieldUntil = state.shieldUntil;
  let boss = { ...b };
  let eventMsg: { text: string; kind: 'Info' | 'Success' | 'Warning' } | null = null;

  // Face & chase player inside East Citadel when not stunned or winding up slam
  if (inArena && state.elapsed >= boss.stunnedUntil && boss.telegraph?.kind !== 'slam') {
    const dx = playerCtx.x - boss.x;
    const dz = playerCtx.z - boss.z;
    const d = Math.hypot(dx, dz);
    if (d > 0.2) {
      boss.yaw = Math.atan2(dx, dz);
    }
    if (d > 3.6) {
      const spd = boss.phase2 ? 4.8 : 3.2;
      const step = Math.min(spd * dt, d - 3.4);
      let nx = boss.x + (dx / d) * step;
      let nz = boss.z + (dz / d) * step;
      const ax = nx - BOSS_ARENA_CENTER[0];
      const az = nz - BOSS_ARENA_CENTER[2];
      const ad = Math.hypot(ax, az);
      if (ad > 9.5) {
        nx = BOSS_ARENA_CENTER[0] + (ax / ad) * 9.5;
        nz = BOSS_ARENA_CENTER[2] + (az / ad) * 9.5;
      }
      boss.x = nx;
      boss.z = nz;
    }
  } else if (inArena) {
    const dx = playerCtx.x - boss.x;
    const dz = playerCtx.z - boss.z;
    if (Math.hypot(dx, dz) > 0.2) {
      boss.yaw = Math.atan2(dx, dz);
    }
  }

  let nextState: GameState = {
    ...state,
    playerHp: nextHp,
    playerHurtAt: hurtAt,
    playerRespawnSeq: respawnSeq,
    shieldUntil,
    boss,
  };

  // Active Pet companion DPS bolt every 1.4s in arena
  if (inArena && nextState.activePet && nextState.elapsed - boss.lastPetBoltAt >= 1.4) {
    const petDmg = Math.max(8, Math.round(getBladeDamage(nextState.bladeLevel) * 0.45));
    nextState = {
      ...nextState,
      boss: { ...nextState.boss, lastPetBoltAt: nextState.elapsed },
    };
    nextState = applyBossDamage(nextState, petDmg, 'basic', 0, nextState.boss.x, nextState.boss.z);
    if (!nextState.boss.active) return nextState;
    boss = { ...nextState.boss };
  }

  // Telegraph resolution & next attack scheduling
  const cfg = BOSSES[boss.id] ?? BOSSES.crystal_golem;
  if (boss.telegraph && nextState.elapsed >= boss.telegraph.firesAt) {
    const tg = boss.telegraph;
    boss.telegraph = null;
    boss.lastSlamAt = nextState.elapsed;
    const rawDmg = Math.round(cfg.attackDamage * (boss.phase2 ? 1.25 : 1.0));
    let hit = false;
    if (tg.kind === 'eruption' && tg.spots) {
      hit = tg.spots.some(([sx, sz]) => Math.hypot(playerCtx.x - sx, playerCtx.z - sz) <= tg.radius);
    } else {
      const pDist = Math.hypot(playerCtx.x - tg.x, playerCtx.z - tg.z);
      hit = pDist <= tg.radius && !(tg.kind === 'nova' && playerCtx.y >= 1.35);
    }

    if (hit && inArena) {
      if (shieldUntil > nextState.elapsed) {
        eventMsg = { text: 'Aegis Barrier blocked Boss shockwave!', kind: 'Info' };
      } else {
        nextHp = Math.max(0, nextHp - rawDmg);
        hurtAt = nextState.elapsed;
        if (nextHp <= 0) {
          nextHp = nextState.playerMaxHp;
          respawnSeq += 1;
          eventMsg = { text: 'Defeated by Boss! Revived back at the Sky Conservatory.', kind: 'Warning' };
        } else {
          eventMsg = { text: `${cfg.name} hit you for -${rawDmg} HP! Dash [C] to block.`, kind: 'Warning' };
        }
      }
    }
  } else if (!boss.telegraph && inArena && nextState.elapsed >= boss.nextAttackAt && nextState.elapsed >= boss.stunnedUntil) {
    const cycle = (boss.attackCycle % 3) + 1;
    boss.attackCycle = cycle;
    const interval = boss.phase2 ? 3.8 : 5.0;
    boss.nextAttackAt = nextState.elapsed + interval;

    if (cycle === 1) {
      boss.telegraph = {
        kind: 'slam',
        label: 'SHOCKWAVE SLAM — Step out or Dash [C]!',
        x: boss.x,
        z: boss.z,
        radius: 6.2,
        startedAt: nextState.elapsed,
        firesAt: nextState.elapsed + 1.15,
      };
    } else if (cycle === 2) {
      const spots: Array<[number, number]> = [0, 1, 2].map(() => [
        Math.max(BOSS_ARENA_CENTER[0] - 10, Math.min(BOSS_ARENA_CENTER[0] + 10, playerCtx.x + (rng() - 0.5) * 6)),
        Math.max(BOSS_ARENA_CENTER[2] - 10, Math.min(BOSS_ARENA_CENTER[2] + 10, playerCtx.z + (rng() - 0.5) * 6)),
      ]);
      boss.telegraph = {
        kind: 'eruption',
        label: 'CRYSTAL ERUPTIONS — Keep Moving!',
        x: playerCtx.x,
        z: playerCtx.z,
        radius: 3.1,
        startedAt: nextState.elapsed,
        firesAt: nextState.elapsed + 1.2,
        spots,
      };
    } else {
      boss.telegraph = {
        kind: 'nova',
        label: 'AETHER NOVA — Jump [Space] or Dash [C]!',
        x: boss.x,
        z: boss.z,
        radius: 11.5,
        startedAt: nextState.elapsed,
        firesAt: nextState.elapsed + 1.25,
      };
    }
  }

  nextState = {
    ...nextState,
    playerHp: nextHp,
    playerHurtAt: hurtAt,
    playerRespawnSeq: respawnSeq,
    boss,
  };
  return eventMsg ? pushEvent(nextState, eventMsg.text, eventMsg.kind) : nextState;
}

export function tickSimulation(
  state: GameState,
  dt: number,
  rng: () => number = Math.random,
  playerCtx?: PlayerSimContext,
): GameState {
  const clampedDt = Math.min(Math.max(dt, 0), 0.1);
  const nextElapsed = state.elapsed + clampedDt;
  const weatherBoost = getWeatherGrowthBoost(state.weatherType);

  let weatherType = state.weatherType;
  let weatherRemaining = Math.max(0, state.weatherRemaining - clampedDt);
  if (weatherType !== 'None' && weatherRemaining <= 0) {
    weatherType = 'None';
    weatherRemaining = 0;
  }

  const nextPlots = state.plots.map((p) => {
    if (!p.crop || p.growth >= 1) return p;
    const crop = CROP_MAP[p.crop];
    if (!crop) return p;
    const wateredMult = p.watered ? 1.5 : 1.0;
    const nextGrowth = Math.min(1, p.growth + (clampedDt / crop.growTime) * weatherBoost * wateredMult);
    return {
      ...p,
      growth: nextGrowth,
    };
  });

  // Combo decay
  let comboHits = state.comboHits;
  let comboMultiplier = state.comboMultiplier;
  if (comboHits > 0) {
    const idle = nextElapsed - state.comboLastBumpAt;
    if (idle > COMBO_WINDOW_SECONDS) {
      const tiersLost = Math.floor((idle - COMBO_WINDOW_SECONDS) / COMBO_DECAY_SECONDS);
      const effective = Math.max(0, comboHits - tiersLost);
      if (effective === 0) {
        comboHits = 0;
        comboMultiplier = 1;
      } else {
        comboMultiplier = COMBO_TIERS[effective - 1] ?? 1;
      }
    }
  }

  // Shop restock countdown
  let nextRestockIn = state.nextRestockIn - clampedDt;
  let shopStock = state.shopStock;
  if (nextRestockIn <= 0) {
    nextRestockIn = SHOP_RESTOCK_SECONDS;
    shopStock = generateShopStock(rng);
  }

  let nextState: GameState = {
    ...state,
    elapsed: nextElapsed,
    plots: nextPlots,
    comboHits,
    comboMultiplier,
    weatherType,
    weatherRemaining,
    nextRestockIn,
    shopStock,
  };

  // Cart driving progress
  if (nextState.cartDelivering) {
    const nextProgress = nextState.cartProgress + clampedDt * 0.38;
    if (nextProgress >= 1) {
      nextState = completeCartDelivery(nextState);
    } else {
      nextState = { ...nextState, cartProgress: nextProgress };
    }
  }

  nextState = stepBossEncounter(nextState, clampedDt, playerCtx, rng);
  return nextState;
}
