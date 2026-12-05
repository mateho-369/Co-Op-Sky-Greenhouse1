import React, { useMemo, useState } from 'react';
import {
  CART_CAPACITY,
  CONSUMABLES,
  CROPS,
  EXTRA_PLOT_COSTS,
  LAND_SLOTS,
  PETS,
  PLOT_POSITIONS,
  REBIRTH_COST,
  REBIRTH_MULTIPLIER_PER_LEVEL,
  TOOLS,
  TREAT_PRODUCTS,
  WEATHER_SHOP,
  type TreatProductKey,
} from '../game/config';
import { getCrateCount, getPayoutMultiplier, isTreatCrate, type GameState } from '../game/engine';
import type { InteractTarget } from '../game/world3d';

export type ModalKind =
  | null
  | 'seedShop'
  | 'upgrades'
  | 'juicer'
  | 'worldStore'
  | 'trade';

export type WorldStoreTab = 'weather' | 'consumables' | 'pets' | 'land';

interface GameHUDProps {
  state: GameState;
  phase: 'playing' | 'paused';
  muted: boolean;
  activeModal: ModalKind;
  worldTab: WorldStoreTab;
  nearbyTarget: InteractTarget | null;
  toastVisible: boolean;
  onOpenModal: (modal: ModalKind, tab?: WorldStoreTab) => void;
  onChangeWorldTab: (tab: WorldStoreTab) => void;
  onToggleMute: () => void;
  onTogglePause: () => void;
  onRestart: () => void;
  onReturnToTitle: () => void;
  onInteractTarget: (target: InteractTarget) => void;
  onSelectSeed: (cropName: string) => void;
  onCycleSeed: () => void;
  onBuySeed: (cropName: string) => void;
  onUpgradeTool: (kind: 'wateringCan' | 'harvestBasket') => void;
  onBuyExtraPlot: () => void;
  onRebirth: () => void;
  onBuyWeather: (key: string) => void;
  onActivateWeather: (key: string) => void;
  onUseConsumable: (key: string) => void;
  onBuyOrTogglePet: (key: string) => void;
  onBuyLand: (slotId: string) => void;
  onJuicer: (product: TreatProductKey) => void;
  onLoadCart: () => void;
  onDeliverCart: () => void;
  onStartTrade: () => void;
  onSetTradeOffer: (amount: number) => void;
  onConfirmTrade: () => void;
  onCancelTrade: () => void;
}

const TIER_ACCENT: Record<string, string> = {
  Common: '#5cb874',
  Uncommon: '#3f95d8',
  Rare: '#9b59b6',
  Epic: '#e67e22',
  Legendary: '#d49b1a',
};

function formatTime(sec: number): string {
  const s = Math.max(0, Math.ceil(sec));
  const m = Math.floor(s / 60);
  const r = s % 60;
  return `${m}:${String(r).padStart(2, '0')}`;
}

export const GameHUD: React.FC<GameHUDProps> = ({
  state,
  phase,
  muted,
  activeModal,
  worldTab,
  nearbyTarget,
  toastVisible,
  onOpenModal,
  onChangeWorldTab,
  onToggleMute,
  onTogglePause,
  onRestart,
  onReturnToTitle,
  onInteractTarget,
  onSelectSeed,
  onCycleSeed,
  onBuySeed,
  onUpgradeTool,
  onBuyExtraPlot,
  onRebirth,
  onBuyWeather,
  onActivateWeather,
  onUseConsumable,
  onBuyOrTogglePet,
  onBuyLand,
  onJuicer,
  onLoadCart,
  onDeliverCart,
  onStartTrade,
  onSetTradeOffer,
  onConfirmTrade,
  onCancelTrade,
}) => {
  const [tradeInput, setTradeInput] = useState<string>('50');

  const crateCount = getCrateCount(state.crates);
  const rawCrateCount = Object.entries(state.crates).reduce(
    (sum, [k, v]) => (!isTreatCrate(k) ? sum + v : sum),
    0,
  );
  const skyJamCount = Object.entries(state.crates).reduce(
    (sum, [k, v]) => (k.startsWith('SkyJam_') ? sum + v : sum),
    0,
  );
  const starCakeCount = Object.entries(state.crates).reduce(
    (sum, [k, v]) => (k.startsWith('StarCake_') ? sum + v : sum),
    0,
  );
  const payoutMult = getPayoutMultiplier(state);
  const selectedSeedCount = state.seedInventory[state.selectedSeed] ?? 0;

  const ownedSeedsList = useMemo(
    () => Object.entries(state.seedInventory).filter(([, count]) => count > 0),
    [state.seedInventory],
  );

  const nearbyLabel = useMemo(() => {
    if (!nearbyTarget) return null;
    switch (nearbyTarget.kind) {
      case 'plot': {
        const plot = state.plots.find((p) => p.id === nearbyTarget.plotId);
        if (!plot) return 'Plot';
        if (!plot.crop) {
          return selectedSeedCount > 0
            ? `[E] Plant ${state.selectedSeed} (Plot ${plot.id})`
            : `[E] Buy Seeds for Plot ${plot.id}`;
        }
        if (plot.growth >= 1) {
          const mut = plot.mutation !== 'Normal' ? ` [${plot.mutation}]` : '';
          return `[E] Harvest ${plot.crop}${mut} (Plot ${plot.id})`;
        }
        return `[E] Water ${plot.crop} (${Math.round(plot.growth * 100)}%)`;
      }
      case 'seedShop':
        return '[E] Open Seed Shop';
      case 'upgrades':
        return '[E] Open Tool Upgrades & Ascension';
      case 'juicer':
        return rawCrateCount > 0
          ? `[E] Open Sky Juicer (${rawCrateCount} raw crate${rawCrateCount > 1 ? 's' : ''})`
          : '[E] Sky Juicer (Need Crop Crate)';
      case 'cart':
        if (state.cartDelivering) return 'Cart Driving Across Rainbow Bridge...';
        return state.cartItems.length > 0
          ? `[E] Drive Cart to Cloud Market (${state.cartItems.length}/${CART_CAPACITY})`
          : '[E] Load Crates into Delivery Cart';
      case 'worldStore':
        return '[E] Open World Store (Weather · Pets · Land)';
      case 'trade':
        return '[E] Trade Coins with Maya';
    }
  }, [nearbyTarget, state.plots, state.cartDelivering, state.cartItems.length, selectedSeedCount, state.selectedSeed, rawCrateCount]);

  return (
    <div className="fixed inset-0 z-20 pointer-events-none flex flex-col justify-between p-3 sm:p-4 select-none">
      {/* ── Top Telemetry Bar ── */}
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div
          className="pointer-events-auto flex flex-wrap items-center gap-4 rounded-xl px-4 py-2.5 shadow-lg"
          style={{
            backgroundColor: 'rgba(255, 248, 231, 0.95)',
            border: '2px solid #8b5a2b',
          }}
        >
          <div>
            <div className="text-[11px] font-bold uppercase tracking-wider text-[#8b5a2b]">Coins</div>
            <div className="font-mono-num text-xl font-bold text-[#4a2e16]" data-testid="hud-coins">
              {state.coins.toLocaleString()}
            </div>
          </div>
          <div className="h-7 w-px bg-[#d8c3a5]" />
          <div>
            <div className="text-[11px] font-bold uppercase tracking-wider text-[#3b7fc4]">Gems</div>
            <div className="font-mono-num text-xl font-bold text-[#2c5e94]" data-testid="hud-gems">
              {state.gems.toLocaleString()}
            </div>
          </div>
          <div className="h-7 w-px bg-[#d8c3a5]" />
          <button
            type="button"
            onClick={onCycleSeed}
            className="cursor-pointer text-left rounded-lg px-2 py-0.5 transition-colors hover:bg-[#f5e7cb]"
            title="Click to cycle owned seeds or open Seed Shop"
          >
            <div className="text-[11px] font-bold uppercase tracking-wider text-[#37884e]">Active Seed</div>
            <div className="text-sm font-bold text-[#2b5839]">
              {state.selectedSeed} <span className="font-mono-num">×{selectedSeedCount}</span>
            </div>
          </button>
          <div className="h-7 w-px bg-[#d8c3a5]" />
          <div>
            <div className="text-[11px] font-bold uppercase tracking-wider text-[#8b5a2b]">Crates / Cart</div>
            <div className="font-mono-num text-sm font-bold text-[#4a2e16]">
              {crateCount} stored · {state.cartItems.length}/{CART_CAPACITY} cart
            </div>
          </div>
          <div className="h-7 w-px bg-[#d8c3a5]" />
          <div>
            <div className="text-[11px] font-bold uppercase tracking-wider text-[#8e44ad]">Rebirths</div>
            <div className="font-mono-num text-sm font-bold text-[#5b2c6f]" data-testid="hud-rebirths">
              #{state.rebirths} (×{(1 + state.rebirths * REBIRTH_MULTIPLIER_PER_LEVEL).toFixed(2)})
            </div>
          </div>
        </div>

        {/* Center Status / Weather / Combo */}
        <div className="flex flex-col items-center gap-2">
          <div
            className="pointer-events-auto flex items-center gap-3 rounded-xl px-4 py-2 shadow-lg"
            style={{
              backgroundColor: 'rgba(255, 248, 231, 0.95)',
              border: '2px solid #8b5a2b',
            }}
          >
            <span className="text-xs font-bold uppercase tracking-wider text-[#6e4b2a]">
              {state.weatherType === 'None'
                ? 'Clear Skies'
                : `${state.weatherType} · ${formatTime(state.weatherRemaining)}`}
            </span>
            {state.comboMultiplier > 1 && (
              <span className="font-mono-num rounded-md bg-[#ffe082] px-2 py-0.5 text-xs font-bold text-[#5e380b] border border-[#d49b1a]">
                Combo ×{state.comboMultiplier.toFixed(2)}
              </span>
            )}
            {payoutMult > 1 && (
              <span className="font-mono-num rounded-md bg-[#d8f5e0] px-2 py-0.5 text-xs font-bold text-[#1f6a37] border border-[#4ab66a]">
                Boost ×{payoutMult.toFixed(2)}
              </span>
            )}
          </div>

          {toastVisible && state.lastEvent && (
            <div
              className="rounded-lg px-4 py-1.5 text-xs sm:text-sm font-bold shadow-md"
              style={{
                backgroundColor:
                  state.lastEvent.kind === 'Warning'
                    ? '#fff0d6'
                    : state.lastEvent.kind === 'Success'
                      ? '#dff7e6'
                      : '#e7f4ff',
                border: `2px solid ${
                  state.lastEvent.kind === 'Warning'
                    ? '#d9822b'
                    : state.lastEvent.kind === 'Success'
                      ? '#379c56'
                      : '#3f95d8'
                }`,
                color: '#3c2512',
              }}
            >
              {state.lastEvent.text}
            </div>
          )}
        </div>

        {/* Right Controls */}
        <div className="pointer-events-auto flex items-center gap-2">
          <button
            type="button"
            onClick={onToggleMute}
            className="cursor-pointer rounded-xl px-3.5 py-2 text-xs font-bold text-[#4a2e16] shadow-md transition-colors hover:bg-[#f7ebd2]"
            style={{
              backgroundColor: 'rgba(255, 248, 231, 0.95)',
              border: '2px solid #8b5a2b',
            }}
            title="Toggle sound (M)"
          >
            {muted ? 'Muted [M]' : 'Audio On [M]'}
          </button>
          <button
            type="button"
            onClick={onTogglePause}
            className="cursor-pointer rounded-xl px-3.5 py-2 text-xs font-bold text-[#4a2e16] shadow-md transition-colors hover:bg-[#f7ebd2]"
            style={{
              backgroundColor: 'rgba(255, 248, 231, 0.95)',
              border: '2px solid #8b5a2b',
            }}
            title="Pause (P)"
          >
            Pause [P]
          </button>
        </div>
      </div>

      {/* ── Center Modals ── */}
      {phase === 'paused' && (
        <div className="pointer-events-auto fixed inset-0 z-40 flex items-center justify-center bg-black/40 p-4">
          <div
            className="w-full max-w-sm rounded-2xl p-6 text-center shadow-2xl"
            style={{ backgroundColor: '#fff8e7', border: '3px solid #8b5a2b' }}
          >
            <h2 className="font-display text-2xl font-bold text-[#4a2e16]">Greenhouse Paused</h2>
            <p className="mt-1 text-sm text-[#6e4b2a]">Your sky crops await your return.</p>
            <div className="mt-5 flex flex-col gap-2.5">
              <button
                type="button"
                onClick={onTogglePause}
                className="cursor-pointer rounded-xl py-2.5 text-sm font-bold text-white"
                style={{ backgroundColor: '#379c56', border: '2px solid #226638' }}
              >
                Resume Playing
              </button>
              <button
                type="button"
                onClick={onRestart}
                className="cursor-pointer rounded-xl py-2.5 text-sm font-bold text-[#4a2e16]"
                style={{ backgroundColor: '#ffe8b8', border: '2px solid #c28e3a' }}
              >
                Restart Island
              </button>
              <button
                type="button"
                onClick={onReturnToTitle}
                className="cursor-pointer rounded-xl py-2.5 text-sm font-bold text-[#6e4b2a]"
                style={{ backgroundColor: '#f3e6d0', border: '2px solid #8b5a2b' }}
              >
                Back to Title
              </button>
            </div>
          </div>
        </div>
      )}

      {phase === 'playing' && activeModal === 'seedShop' && (
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-black/35 p-4">
          <div
            className="flex max-h-[82vh] w-full max-w-3xl flex-col rounded-2xl shadow-2xl"
            style={{ backgroundColor: '#fff8e7', border: '3px solid #8b5a2b' }}
          >
            <div className="flex items-center justify-between border-b-2 border-[#d8c3a5] px-5 py-3.5">
              <div>
                <h2 className="font-display text-xl font-bold text-[#4a2e16]">Sky Seed Shop</h2>
                <div className="text-xs font-semibold text-[#6e4b2a]">
                  Coins: <span className="font-mono-num">{state.coins}</span> · Next restock in{' '}
                  <span className="font-mono-num">{formatTime(state.nextRestockIn)}</span>
                </div>
              </div>
              <button
                type="button"
                onClick={() => onOpenModal(null)}
                className="cursor-pointer rounded-lg px-3 py-1.5 text-sm font-bold text-[#4a2e16] bg-[#f0dec0] border border-[#8b5a2b]"
              >
                Close
              </button>
            </div>

            {ownedSeedsList.length > 0 && (
              <div className="flex flex-wrap items-center gap-2 border-b border-[#e7d7bd] bg-[#fdf1d6] px-5 py-2.5">
                <span className="text-xs font-bold text-[#6e4b2a]">Your Seed Bag:</span>
                {ownedSeedsList.map(([name, count]) => (
                  <button
                    key={name}
                    type="button"
                    onClick={() => onSelectSeed(name)}
                    className="cursor-pointer rounded-lg px-2.5 py-1 text-xs font-bold transition-colors"
                    style={{
                      backgroundColor: state.selectedSeed === name ? '#379c56' : '#ffffff',
                      color: state.selectedSeed === name ? '#ffffff' : '#4a2e16',
                      border: `1.5px solid ${state.selectedSeed === name ? '#226638' : '#8b5a2b'}`,
                    }}
                  >
                    {name} ×{count}
                  </button>
                ))}
              </div>
            )}

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5 overflow-y-auto p-5">
              {CROPS.map((crop) => {
                const stock = state.shopStock[crop.name] ?? 0;
                const canAfford = state.coins >= crop.seedCost;
                const owned = state.seedInventory[crop.name] ?? 0;
                return (
                  <div
                    key={crop.name}
                    className="flex items-center justify-between gap-3 rounded-xl bg-white p-3 border-2 border-[#e2cfb0]"
                  >
                    <div className="min-w-0">
                      <div className="flex items-center gap-2">
                        <span
                          className="inline-block h-3 w-3 shrink-0 rounded-sm border border-black/20"
                          style={{ backgroundColor: crop.color }}
                        />
                        <span className="font-display text-sm font-bold text-[#4a2e16] truncate">
                          {crop.name}
                        </span>
                        <span
                          className="rounded px-1.5 py-0.5 text-[10px] font-bold text-white"
                          style={{ backgroundColor: TIER_ACCENT[crop.tier] ?? '#777' }}
                        >
                          {crop.tier}
                        </span>
                      </div>
                      <div className="mt-1 text-xs text-[#6e4b2a] font-mono-num">
                        Grow {crop.growTime}s · Sell {crop.sellValue}c · Stock {stock}
                        {owned > 0 ? ` · Bag ${owned}` : ''}
                      </div>
                    </div>
                    <button
                      type="button"
                      disabled={stock <= 0 || !canAfford}
                      onClick={() => onBuySeed(crop.name)}
                      className="cursor-pointer shrink-0 rounded-lg px-3 py-1.5 text-xs font-bold text-white disabled:cursor-not-allowed disabled:opacity-45"
                      style={{
                        backgroundColor: stock > 0 && canAfford ? '#379c56' : '#9c8c78',
                      }}
                    >
                      {stock <= 0 ? 'Sold Out' : `Buy ${crop.seedCost}c`}
                    </button>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      )}

      {phase === 'playing' && activeModal === 'upgrades' && (
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-black/35 p-4">
          <div
            className="flex max-h-[82vh] w-full max-w-lg flex-col rounded-2xl shadow-2xl"
            style={{ backgroundColor: '#fff8e7', border: '3px solid #8b5a2b' }}
          >
            <div className="flex items-center justify-between border-b-2 border-[#d8c3a5] px-5 py-3.5">
              <h2 className="font-display text-xl font-bold text-[#4a2e16]">Tool Upgrades &amp; Ascension</h2>
              <button
                type="button"
                onClick={() => onOpenModal(null)}
                className="cursor-pointer rounded-lg px-3 py-1.5 text-sm font-bold text-[#4a2e16] bg-[#f0dec0] border border-[#8b5a2b]"
              >
                Close
              </button>
            </div>
            <div className="space-y-3 overflow-y-auto p-5">
              {(['wateringCan', 'harvestBasket'] as const).map((kind) => {
                const tool = TOOLS[kind];
                const level = kind === 'wateringCan' ? state.toolLevel : state.basketLevel;
                const currentTier = tool.tiers[level - 1];
                const nextTier = tool.tiers[level];
                const canAfford = nextTier ? state.coins >= nextTier.cost : false;
                return (
                  <div
                    key={kind}
                    className="flex items-center justify-between gap-4 rounded-xl bg-white p-4 border-2 border-[#e2cfb0]"
                  >
                    <div>
                      <div className="font-display text-base font-bold text-[#4a2e16]">
                        {tool.name} ({currentTier?.name ?? 'Starter'})
                      </div>
                      <div className="text-xs text-[#6e4b2a]">
                        {kind === 'wateringCan'
                          ? 'Tier 2+ splashes neighboring plots when watering!'
                          : 'Tier 2+ harvests adjacent mature plots together!'}
                      </div>
                    </div>
                    {nextTier ? (
                      <button
                        type="button"
                        disabled={!canAfford}
                        onClick={() => onUpgradeTool(kind)}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-bold text-white disabled:cursor-not-allowed disabled:opacity-45"
                        style={{ backgroundColor: canAfford ? '#3f95d8' : '#9c8c78' }}
                      >
                        Upgrade {nextTier.name} ({nextTier.cost}c)
                      </button>
                    ) : (
                      <span className="rounded-lg bg-[#d8f5e0] px-3 py-1.5 text-xs font-bold text-[#1f6a37]">
                        Max Tier
                      </span>
                    )}
                  </div>
                );
              })}

              {/* Extra Garden Plots (7 & 8) */}
              {(() => {
                const nextIdx = state.unlockedExtraPlots;
                const hasMore = nextIdx < EXTRA_PLOT_COSTS.length;
                const nextCost = hasMore ? EXTRA_PLOT_COSTS[nextIdx] : 0;
                const canAfford = hasMore && state.coins >= nextCost;
                return (
                  <div className="flex items-center justify-between gap-4 rounded-xl bg-white p-4 border-2 border-[#e2cfb0]">
                    <div>
                      <div className="font-display text-base font-bold text-[#4a2e16]">
                        Extra Greenhouse Plots ({state.plots.length}/8)
                      </div>
                      <div className="text-xs text-[#6e4b2a]">
                        Add Plot {PLOT_POSITIONS.length + 1} &amp; Plot {PLOT_POSITIONS.length + 2} beside the greenhouse wings.
                      </div>
                    </div>
                    {hasMore ? (
                      <button
                        type="button"
                        disabled={!canAfford}
                        onClick={onBuyExtraPlot}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-bold text-white disabled:cursor-not-allowed disabled:opacity-45"
                        style={{ backgroundColor: canAfford ? '#379c56' : '#9c8c78' }}
                      >
                        Unlock Plot {state.plots.length + 1} ({nextCost.toLocaleString()}c)
                      </button>
                    ) : (
                      <span className="rounded-lg bg-[#d8f5e0] px-3 py-1.5 text-xs font-bold text-[#1f6a37]">
                        8/8 Unlocked
                      </span>
                    )}
                  </div>
                );
              })()}

              {/* Sky Ascension (Rebirth) */}
              {(() => {
                const canRebirth = state.coins >= REBIRTH_COST;
                const nextPct = Math.round((state.rebirths + 1) * REBIRTH_MULTIPLIER_PER_LEVEL * 100);
                return (
                  <div className="flex items-center justify-between gap-4 rounded-xl bg-[#faf3ff] p-4 border-2 border-[#c69ee0]">
                    <div>
                      <div className="font-display text-base font-bold text-[#4a2064]">
                        Sky Ascension (Rebirth #{state.rebirths + 1})
                      </div>
                      <div className="text-xs text-[#653882]">
                        Spend {REBIRTH_COST.toLocaleString()}c to permanently boost all coin payouts to +{nextPct}%.
                      </div>
                    </div>
                    <button
                      type="button"
                      disabled={!canRebirth}
                      onClick={onRebirth}
                      className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-bold text-white disabled:cursor-not-allowed disabled:opacity-45"
                      style={{ backgroundColor: canRebirth ? '#8e44ad' : '#9c8c78' }}
                    >
                      Ascend ({REBIRTH_COST.toLocaleString()}c)
                    </button>
                  </div>
                );
              })()}
            </div>
          </div>
        </div>
      )}

      {phase === 'playing' && activeModal === 'juicer' && (
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-black/35 p-4">
          <div
            className="w-full max-w-md rounded-2xl shadow-2xl"
            style={{ backgroundColor: '#fff8e7', border: '3px solid #8b5a2b' }}
          >
            <div className="flex items-center justify-between border-b-2 border-[#d8c3a5] px-5 py-3.5">
              <div>
                <h2 className="font-display text-xl font-bold text-[#4a2e16]">Sky Juicer</h2>
                <div className="font-mono-num text-xs font-semibold text-[#6e4b2a]">
                  Raw Crates: {rawCrateCount} · Sky Jam: {skyJamCount} · Star Cake: {starCakeCount}
                </div>
              </div>
              <button
                type="button"
                onClick={() => onOpenModal(null)}
                className="cursor-pointer rounded-lg px-3 py-1.5 text-sm font-bold text-[#4a2e16] bg-[#f0dec0] border border-[#8b5a2b]"
              >
                Close
              </button>
            </div>
            <div className="space-y-3 p-5">
              {rawCrateCount <= 0 && (
                <div className="rounded-xl bg-[#fff0d6] border border-[#d9822b] px-3.5 py-2.5 text-xs font-semibold text-[#5e380b]">
                  Harvest mature crops first to collect raw crop crates for processing.
                </div>
              )}
              {(['SkyJam', 'StarCake'] as const).map((productKey) => {
                const info = TREAT_PRODUCTS[productKey];
                return (
                  <div
                    key={productKey}
                    className="flex items-center justify-between gap-3 rounded-xl bg-white p-4 border-2 border-[#e2cfb0]"
                  >
                    <div>
                      <div className="font-display text-base font-bold text-[#4a2e16]">{info.label}</div>
                      <div className="text-xs text-[#6e4b2a]">{info.description}</div>
                    </div>
                    <button
                      type="button"
                      disabled={rawCrateCount <= 0}
                      onClick={() => onJuicer(productKey)}
                      className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-bold text-white disabled:cursor-not-allowed disabled:opacity-45"
                      style={{
                        backgroundColor:
                          rawCrateCount > 0 ? (productKey === 'SkyJam' ? '#d95b8f' : '#e67e22') : '#9c8c78',
                      }}
                    >
                      {productKey === 'SkyJam' ? 'Craft Sky Jam' : 'Bake Star Cake'}
                    </button>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      )}

      {phase === 'playing' && activeModal === 'worldStore' && (
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-black/35 p-4">
          <div
            className="flex max-h-[82vh] w-full max-w-3xl flex-col rounded-2xl shadow-2xl"
            style={{ backgroundColor: '#fff8e7', border: '3px solid #8b5a2b' }}
          >
            <div className="flex items-center justify-between border-b-2 border-[#d8c3a5] px-5 py-3.5">
              <div>
                <h2 className="font-display text-xl font-bold text-[#4a2e16]">World Store</h2>
                <div className="text-xs font-semibold text-[#6e4b2a]">
                  Coins: <span className="font-mono-num">{state.coins}</span> · Weather, Boosts, Flying Pets &amp; Sky Land
                </div>
              </div>
              <button
                type="button"
                onClick={() => onOpenModal(null)}
                className="cursor-pointer rounded-lg px-3 py-1.5 text-sm font-bold text-[#4a2e16] bg-[#f0dec0] border border-[#8b5a2b]"
              >
                Close
              </button>
            </div>

            <div className="flex flex-wrap gap-2 border-b border-[#e7d7bd] bg-[#fdf1d6] px-5 py-2.5">
              {(
                [
                  ['weather', 'Weather'],
                  ['consumables', 'Consumables'],
                  ['pets', 'Flying Pets'],
                  ['land', 'Buy Land'],
                ] as const
              ).map(([tabKey, label]) => (
                <button
                  key={tabKey}
                  type="button"
                  onClick={() => onChangeWorldTab(tabKey)}
                  className="cursor-pointer rounded-lg px-3.5 py-1.5 text-xs font-bold transition-colors"
                  style={{
                    backgroundColor: worldTab === tabKey ? '#8b5a2b' : '#ffffff',
                    color: worldTab === tabKey ? '#ffffff' : '#4a2e16',
                    border: '1.5px solid #8b5a2b',
                  }}
                >
                  {label}
                </button>
              ))}
            </div>

            <div className="space-y-3 overflow-y-auto p-5">
              {worldTab === 'weather' &&
                WEATHER_SHOP.map((w) => {
                  const held = state.weatherTickets[w.key] ?? 0;
                  const canAfford = state.coins >= w.cost;
                  return (
                    <div
                      key={w.key}
                      className="flex flex-wrap items-center justify-between gap-3 rounded-xl bg-white p-3.5 border-2 border-[#e2cfb0]"
                    >
                      <div>
                        <div className="font-display text-base font-bold text-[#4a2e16]">
                          {w.label} <span className="font-mono-num text-xs text-[#3f95d8]">(Held: {held})</span>
                        </div>
                        <div className="text-xs text-[#6e4b2a]">{w.description}</div>
                      </div>
                      <div className="flex items-center gap-2">
                        <button
                          type="button"
                          disabled={!canAfford}
                          onClick={() => onBuyWeather(w.key)}
                          className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-bold text-white disabled:opacity-45"
                          style={{ backgroundColor: canAfford ? '#3f95d8' : '#9c8c78' }}
                        >
                          Buy ({w.cost}c)
                        </button>
                        <button
                          type="button"
                          disabled={held <= 0}
                          onClick={() => onActivateWeather(w.key)}
                          className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-bold text-white disabled:opacity-45"
                          style={{ backgroundColor: held > 0 ? '#379c56' : '#9c8c78' }}
                        >
                          Activate
                        </button>
                      </div>
                    </div>
                  );
                })}

              {worldTab === 'consumables' &&
                CONSUMABLES.map((item) => {
                  const cdLeft = Math.max(0, Math.ceil((state.consumableCooldowns[item.key] ?? 0) - state.elapsed));
                  const canAfford = state.coins >= item.cost;
                  return (
                    <div
                      key={item.key}
                      className="flex items-center justify-between gap-3 rounded-xl bg-white p-3.5 border-2 border-[#e2cfb0]"
                    >
                      <div>
                        <div className="font-display text-base font-bold text-[#4a2e16]">{item.label}</div>
                        <div className="text-xs text-[#6e4b2a]">{item.description}</div>
                      </div>
                      <button
                        type="button"
                        disabled={!canAfford || cdLeft > 0}
                        onClick={() => onUseConsumable(item.key)}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-bold text-white disabled:opacity-45"
                        style={{ backgroundColor: canAfford && cdLeft === 0 ? '#e67e22' : '#9c8c78' }}
                      >
                        {cdLeft > 0 ? `Cooldown ${cdLeft}s` : `Use (${item.cost}c)`}
                      </button>
                    </div>
                  );
                })}

              {worldTab === 'pets' &&
                PETS.map((pet) => {
                  const owned = !!state.pets[pet.key];
                  const active = state.activePet === pet.key;
                  const canAfford = state.coins >= pet.cost;
                  return (
                    <div
                      key={pet.key}
                      className="flex items-center justify-between gap-3 rounded-xl bg-white p-3.5 border-2 border-[#e2cfb0]"
                    >
                      <div className="flex items-center gap-3">
                        <span
                          className="inline-block h-6 w-6 rounded-md border border-black/20"
                          style={{ backgroundColor: pet.bodyColor }}
                        />
                        <div>
                          <div className="font-display text-base font-bold text-[#4a2e16]">{pet.name}</div>
                          <div className="text-xs text-[#6e4b2a]">
                            Orbit {pet.orbitRadius}m · Altitude {pet.flightHeight}m · Speed {pet.flightSpeed}
                          </div>
                        </div>
                      </div>
                      <button
                        type="button"
                        disabled={!owned && !canAfford}
                        onClick={() => onBuyOrTogglePet(pet.key)}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-bold text-white disabled:opacity-45"
                        style={{
                          backgroundColor: active
                            ? '#d9822b'
                            : owned
                              ? '#379c56'
                              : canAfford
                                ? '#8e44ad'
                                : '#9c8c78',
                        }}
                      >
                        {active ? 'Dismiss' : owned ? 'Summon' : `Adopt (${pet.cost}c)`}
                      </button>
                    </div>
                  );
                })}

              {worldTab === 'land' &&
                LAND_SLOTS.map((slot) => {
                  const unlocked = state.ownedLand.includes(slot.id);
                  const canAfford = state.coins >= slot.price;
                  return (
                    <div
                      key={slot.id}
                      className="flex items-center justify-between gap-3 rounded-xl bg-white p-3.5 border-2 border-[#e2cfb0]"
                    >
                      <div>
                        <div className="font-display text-base font-bold text-[#4a2e16]">{slot.label}</div>
                        <div className="text-xs text-[#6e4b2a]">{slot.description}</div>
                      </div>
                      {unlocked ? (
                        <span className="rounded-lg bg-[#d8f5e0] px-3 py-1.5 text-xs font-bold text-[#1f6a37]">
                          Unlocked
                        </span>
                      ) : (
                        <button
                          type="button"
                          disabled={!canAfford}
                          onClick={() => onBuyLand(slot.id)}
                          className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-bold text-white disabled:opacity-45"
                          style={{ backgroundColor: canAfford ? '#379c56' : '#9c8c78' }}
                        >
                          Unlock ({slot.price}c)
                        </button>
                      )}
                    </div>
                  );
                })}
            </div>
          </div>
        </div>
      )}

      {phase === 'playing' && activeModal === 'trade' && (
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-black/35 p-4">
          <div
            className="w-full max-w-md rounded-2xl shadow-2xl"
            style={{ backgroundColor: '#fff8e7', border: '3px solid #8b5a2b' }}
          >
            <div className="flex items-center justify-between border-b-2 border-[#d8c3a5] px-5 py-3.5">
              <h2 className="font-display text-xl font-bold text-[#4a2e16]">Co-Op Trade Post</h2>
              <button
                type="button"
                onClick={() => {
                  if (state.trade.active) onCancelTrade();
                  onOpenModal(null);
                }}
                className="cursor-pointer rounded-lg px-3 py-1.5 text-sm font-bold text-[#4a2e16] bg-[#f0dec0] border border-[#8b5a2b]"
              >
                Close
              </button>
            </div>

            {!state.trade.active ? (
              <div className="p-5 text-center space-y-4">
                <p className="text-sm text-[#6e4b2a]">
                  Trade coins safely with your sky island partner <strong>Maya</strong> using symmetric mutual confirmation.
                </p>
                <button
                  type="button"
                  onClick={onStartTrade}
                  className="cursor-pointer rounded-xl px-6 py-2.5 text-sm font-bold text-white"
                  style={{ backgroundColor: '#379c56', border: '2px solid #226638' }}
                >
                  Open Trade with Maya
                </button>
              </div>
            ) : (
              <div className="p-5 space-y-4">
                <div className="grid grid-cols-2 gap-3">
                  <div className="rounded-xl bg-white p-3 border-2 border-[#e2cfb0]">
                    <div className="text-xs font-bold text-[#8b5a2b]">Your Offer</div>
                    <div className="font-mono-num text-xl font-bold text-[#4a2e16]">
                      {state.trade.myOffer}c
                    </div>
                    <div className="mt-1 text-[11px] font-bold text-[#379c56]">
                      {state.trade.myConfirmed ? 'Confirmed' : 'Pending'}
                    </div>
                  </div>
                  <div className="rounded-xl bg-white p-3 border-2 border-[#e2cfb0]">
                    <div className="text-xs font-bold text-[#8b5a2b]">{state.trade.partnerName}</div>
                    <div className="font-mono-num text-xl font-bold text-[#4a2e16]">
                      {state.trade.partnerOffer}c
                    </div>
                    <div className="mt-1 text-[11px] font-bold text-[#3f95d8]">
                      {state.trade.partnerConfirmed ? 'Confirmed' : 'Waiting'}
                    </div>
                  </div>
                </div>

                <div className="flex items-center gap-2">
                  <input
                    type="number"
                    min={0}
                    max={state.coins}
                    value={tradeInput}
                    onChange={(e) => setTradeInput(e.target.value)}
                    aria-label="Coin offer amount"
                    className="w-28 rounded-lg border-2 border-[#8b5a2b] bg-white px-2.5 py-1.5 font-mono-num text-sm font-bold text-[#4a2e16]"
                  />
                  <button
                    type="button"
                    onClick={() => onSetTradeOffer(Number(tradeInput) || 0)}
                    className="cursor-pointer rounded-lg bg-[#8b5a2b] px-3 py-1.5 text-xs font-bold text-white"
                  >
                    Set Offer
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      const amt = Math.min(state.coins, 100);
                      setTradeInput(String(amt));
                      onSetTradeOffer(amt);
                    }}
                    className="cursor-pointer rounded-lg bg-[#f0dec0] px-2.5 py-1.5 text-xs font-bold text-[#4a2e16] border border-[#8b5a2b]"
                  >
                    100c
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      setTradeInput('0');
                      onSetTradeOffer(0);
                    }}
                    className="cursor-pointer rounded-lg bg-[#f0dec0] px-2.5 py-1.5 text-xs font-bold text-[#4a2e16] border border-[#8b5a2b]"
                  >
                    0
                  </button>
                </div>

                <div className="flex items-center justify-between gap-2 pt-1">
                  <button
                    type="button"
                    onClick={onCancelTrade}
                    className="cursor-pointer rounded-xl px-4 py-2 text-xs font-bold text-[#6e4b2a] bg-[#f3e6d0] border border-[#8b5a2b]"
                  >
                    Cancel
                  </button>
                  <button
                    type="button"
                    onClick={onConfirmTrade}
                    className="cursor-pointer flex-1 rounded-xl px-4 py-2 text-xs font-bold text-white"
                    style={{
                      backgroundColor:
                        state.trade.myConfirmed && state.trade.partnerConfirmed ? '#3f95d8' : '#379c56',
                    }}
                  >
                    {state.trade.myConfirmed && state.trade.partnerConfirmed
                      ? 'Finalize Coin Swap'
                      : 'Confirm My Offer'}
                  </button>
                </div>
              </div>
            )}
          </div>
        </div>
      )}

      {/* ── Bottom Dock & Nearby Context Action ── */}
      <div className="flex flex-col items-center gap-2">
        {phase === 'playing' && nearbyTarget && nearbyLabel && !activeModal && (
          <button
            type="button"
            onClick={() => onInteractTarget(nearbyTarget)}
            className="pointer-events-auto cursor-pointer rounded-xl px-5 py-2 text-xs sm:text-sm font-bold text-white shadow-lg transition-transform hover:scale-[1.03]"
            style={{
              backgroundColor: '#379c56',
              border: '2px solid #226638',
            }}
          >
            {nearbyLabel}
          </button>
        )}

        <div
          className="pointer-events-auto flex flex-wrap items-center justify-center gap-2 rounded-2xl px-3.5 py-2.5 shadow-xl"
          style={{
            backgroundColor: 'rgba(255, 248, 231, 0.95)',
            border: '2px solid #8b5a2b',
          }}
        >
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'seedShop' ? null : 'seedShop')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-bold text-[#4a2e16] bg-[#ffe8b8] border border-[#c28e3a] hover:bg-[#ffdc94]"
          >
            Seed Shop
          </button>
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'upgrades' ? null : 'upgrades')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-bold text-[#4a2e16] bg-[#d8f1ff] border border-[#56a6d8] hover:bg-[#bde6ff]"
          >
            Upgrades
          </button>
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'worldStore' ? null : 'worldStore', 'weather')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-bold text-[#4a2e16] bg-[#f7d9eb] border border-[#c96ea6] hover:bg-[#f2c3df]"
          >
            World Store
          </button>
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'trade' ? null : 'trade')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-bold text-[#4a2e16] bg-[#e6dcff] border border-[#8e6ee0] hover:bg-[#d7c6ff]"
          >
            Trade (Maya)
          </button>
          <div className="h-5 w-px bg-[#d8c3a5]" />
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'juicer' ? null : 'juicer')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-bold text-white bg-[#d95b8f] border border-[#a83868] hover:bg-[#c84d80]"
          >
            Sky Juicer ({rawCrateCount})
          </button>
          <button
            type="button"
            onClick={onLoadCart}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-bold text-[#4a2e16] bg-[#f4e4c7] border border-[#8b5a2b] hover:bg-[#ecd4aa]"
          >
            Load Cart ({state.cartItems.length}/{CART_CAPACITY})
          </button>
          <button
            type="button"
            onClick={onDeliverCart}
            disabled={state.cartDelivering}
            className="cursor-pointer rounded-lg px-3.5 py-1.5 text-xs font-bold text-white bg-[#379c56] border border-[#226638] hover:bg-[#2f884a] disabled:opacity-50"
          >
            {state.cartDelivering ? 'Delivering...' : 'Deliver Cart'}
          </button>
        </div>
      </div>
    </div>
  );
};
