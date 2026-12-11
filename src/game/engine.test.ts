import test from 'node:test';
import assert from 'node:assert/strict';
import { BOSS_ARENA_CENTER, BOSSES } from './config';
import {
  activateWeatherTicket,
  attackBossBasic,
  buyExtraPlot,
  buyLand,
  buyPet,
  buySeed,
  buyWeatherTicket,
  confirmTrade,
  createInitialGameState,
  createSeededRng,
  getBladeDamage,
  getWeatherGrowthBoost,
  harvestPlot,
  loadCart,
  plantSeed,
  processAtJuicer,
  rebirthPlayer,
  setTradeOffer,
  startCartDelivery,
  startTrade,
  stepBossEncounter,
  summonBoss,
  tickSimulation,
  togglePet,
  upgradeBlade,
  useCombatSkill,
  useConsumable,
  waterPlot,
} from './engine';

test('starter state starts with 50 coins and 1 Sunberry seed', () => {
  const s = createInitialGameState(createSeededRng(1));
  assert.equal(s.coins, 50);
  assert.equal(s.seedInventory.Sunberry, 1);
  assert.equal(s.plots.length, 6);
});

test('farming loop: plant, water, grow, harvest, juicer, and cart delivery', () => {
  let s = createInitialGameState(createSeededRng(2));
  s = plantSeed(s, 1, 'Sunberry');
  assert.equal(s.seedInventory.Sunberry, undefined);
  assert.equal(s.plots[0].crop, 'Sunberry');

  s = waterPlot(s, 1);
  assert.equal(s.plots[0].watered, true);
  assert.ok(s.plots[0].growth >= 0.5);
  assert.equal(s.comboMultiplier, 1.5);

  // Advance simulation until mature
  for (let i = 0; i < 120; i++) {
    s = tickSimulation(s, 0.1, createSeededRng(2));
  }
  assert.equal(s.plots[0].growth, 1);

  s = harvestPlot(s, 1, () => 0.99);
  assert.equal(s.plots[0].crop, null);
  assert.equal(s.crates.Sunberry, 1);
  assert.ok(s.coins > 50);

  // Convert at Sky Juicer & deliver via cart
  s = processAtJuicer(s, 'SkyJam');
  assert.equal(s.crates.Sunberry, undefined);
  assert.equal(s.crates.SkyJam_Sunberry, 1);

  s = loadCart(s);
  assert.equal(s.cartItems.length, 1);
  s = startCartDelivery(s);
  assert.equal(s.cartDelivering, true);

  const coinsBeforeDelivery = s.coins;
  for (let i = 0; i < 40; i++) {
    s = tickSimulation(s, 0.1);
  }
  assert.equal(s.cartDelivering, false);
  assert.equal(s.cartItems.length, 0);
  assert.ok(s.coins > coinsBeforeDelivery);
});

test('world store: pet summon, land unlock, weather ticket, and consumables work', () => {
  let s = createInitialGameState(createSeededRng(3));
  s = { ...s, coins: 5000 };

  s = buyPet(s, 'fairy');
  assert.equal(s.pets.fairy, true);
  assert.equal(s.activePet, 'fairy');

  s = togglePet(s, 'fairy');
  assert.equal(s.activePet, null);

  s = buyLand(s, 'east1');
  assert.deepEqual(s.ownedLand, ['east1']);

  s = buyWeatherTicket(s, 'RainbowRain');
  assert.equal(s.weatherTickets.RainbowRain, 1);
  s = activateWeatherTicket(s, 'RainbowRain');
  assert.equal(s.weatherType, 'RainbowRain');

  s = buySeed(s, 'Sunberry');
  s = plantSeed(s, 2, 'Sunberry');
  s = useConsumable(s, 'instantGrow');
  assert.equal(s.plots[1].growth, 1);
});

test('fixed trading requires mutual confirmation and swaps coins accurately', () => {
  let s = createInitialGameState(createSeededRng(4));
  s = { ...s, coins: 300, partnerCoins: 400 };
  s = startTrade(s);
  assert.equal(s.trade.active, true);

  s = setTradeOffer(s, 100);
  assert.equal(s.trade.myOffer, 100);
  assert.ok(s.trade.partnerOffer > 0);
  assert.equal(s.trade.myConfirmed, false);

  // First confirmation sets confirmation flags without executing swap prematurely
  s = confirmTrade(s);
  assert.equal(s.trade.active, true);
  assert.equal(s.trade.myConfirmed, true);
  assert.equal(s.trade.partnerConfirmed, true);
  assert.equal(s.coins, 300);

  // Changing offer resets confirmations
  const expectedPartnerOffer = s.trade.partnerOffer;
  s = setTradeOffer(s, 100);
  assert.equal(s.trade.myConfirmed, false);
  assert.equal(s.trade.partnerConfirmed, false);

  // Confirm -> finalize swaps exact coins
  s = confirmTrade(s);
  s = confirmTrade(s);
  assert.equal(s.trade.active, false);
  assert.equal(s.coins, 300 - 100 + expectedPartnerOffer);
  assert.equal(s.partnerCoins, 400 - expectedPartnerOffer + 100);
});

test('extra plots, Star Cake, CosmicStorm weather, and Rebirth progression', () => {
  let s = createInitialGameState(createSeededRng(5));
  s = { ...s, coins: 1_010_000, crates: { Sunberry: 1 } };

  // Bake Star Cake treat
  s = processAtJuicer(s, 'StarCake');
  assert.equal(s.crates.StarCake_Sunberry, 1);

  // Unlock plots 7 & 8
  s = buyExtraPlot(s);
  s = buyExtraPlot(s);
  assert.equal(s.plots.length, 8);
  assert.equal(s.unlockedExtraPlots, 2);

  // Cosmic Storm has 4x growth boost and auto-waters + mutates
  assert.equal(getWeatherGrowthBoost('CosmicStorm'), 4);
  s = plantSeed(s, 7, 'Sunberry');
  s = buyWeatherTicket(s, 'CosmicStorm');
  s = activateWeatherTicket(s, 'CosmicStorm', () => 0.1);
  assert.equal(s.plots[6].watered, true);
  assert.ok(s.plots[6].growth >= 0.8);

  // Rebirth at 1,000,000c
  s = rebirthPlayer(s);
  assert.equal(s.rebirths, 1);
  assert.ok(s.coins < 20_000);
});

test('combat skills, Celestial Blade upgrades, Boss Phase 2 enrage, Aegis block, and rewards', () => {
  let s = createInitialGameState(createSeededRng(7));
  s = { ...s, coins: 5000, elapsed: 5 };

  // Upgrade Celestial Blade twice (level 1 -> 3)
  assert.equal(getBladeDamage(s.bladeLevel), 22);
  s = upgradeBlade(s);
  s = upgradeBlade(s);
  assert.equal(s.bladeLevel, 3);
  assert.equal(getBladeDamage(s.bladeLevel), 64);

  const bx = BOSS_ARENA_CENTER[0];
  const bz = BOSS_ARENA_CENTER[2];
  const arenaPlayerPos: [number, number] = [bx, bz + 5];

  // Boss actively chases player inside arena
  const chased = stepBossEncounter(s, 0.25, { x: bx, y: 0, z: bz + 6 });
  assert.ok(chased.boss.z > s.boss.z);

  // Out-of-range strike refuses damage cleanly
  const outRange = attackBossBasic(s, [0, 0], () => 0.5);
  assert.equal(outRange.boss.hp, s.boss.hp);

  // Basic strike in range deals damage & crit
  const prevHp = s.boss.hp;
  s = attackBossBasic(s, arenaPlayerPos, () => 0.5);
  assert.equal(s.boss.hp, prevHp - 64);

  // Crescent Slash & Celestial Starfall apply cooldowns, stagger, and trigger Phase 2 below 50% HP
  s = useCombatSkill(s, 'slash', arenaPlayerPos);
  assert.ok(s.skillCooldowns.slash > s.elapsed);
  assert.ok(s.boss.stunnedUntil > s.elapsed);

  // Drop boss below 50% HP via Starfall
  s = { ...s, boss: { ...s.boss, hp: Math.round(s.boss.maxHp * 0.52) } };
  s = useCombatSkill(s, 'starfall', arenaPlayerPos);
  assert.equal(s.boss.phase2, true);

  // Aegis Dash creates barrier and blocks active Shockwave Slam damage
  s = useCombatSkill(s, 'dash', arenaPlayerPos);
  assert.ok(s.shieldUntil > s.elapsed);
  s = {
    ...s,
    boss: {
      ...s.boss,
      telegraph: {
        kind: 'slam',
        label: 'SLAM',
        x: bx,
        z: bz + 4,
        radius: 6.2,
        startedAt: s.elapsed - 1,
        firesAt: s.elapsed + 0.05,
      },
    },
  };
  const hpBeforeSlam = s.playerHp;
  s = tickSimulation(s, 0.1, createSeededRng(7), { x: bx, y: 0, z: bz + 5 });
  assert.equal(s.playerHp, hpBeforeSlam);
  assert.equal(s.boss.telegraph, null);

  // Defeating boss grants Coins, Gems, increments bossKills, and summonBoss respawns Ignis Sky Wyrm
  const coinsBeforeKill = s.coins;
  const gemsBeforeKill = s.gems;
  s = { ...s, elapsed: s.elapsed + 12, boss: { ...s.boss, hp: 30 } };
  s = attackBossBasic(s, arenaPlayerPos, () => 0.5);
  assert.equal(s.boss.active, false);
  assert.equal(s.bossKills, 1);
  assert.ok(s.coins >= coinsBeforeKill + BOSSES.crystal_golem.coinReward);
  assert.equal(s.gems, gemsBeforeKill + BOSSES.crystal_golem.gemReward);

  s = summonBoss(s, 'ignis_wyrm');
  assert.equal(s.boss.active, true);
  assert.equal(s.boss.id, 'ignis_wyrm');
});

