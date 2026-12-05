import test from 'node:test';
import assert from 'node:assert/strict';
import {
  activateWeatherTicket,
  buyExtraPlot,
  buyLand,
  buyPet,
  buySeed,
  buyWeatherTicket,
  confirmTrade,
  createInitialGameState,
  createSeededRng,
  getWeatherGrowthBoost,
  harvestPlot,
  loadCart,
  plantSeed,
  processAtJuicer,
  rebirthPlayer,
  setTradeOffer,
  startCartDelivery,
  startTrade,
  tickSimulation,
  togglePet,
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
