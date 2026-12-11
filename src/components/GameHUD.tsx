import React, { useEffect, useMemo, useState } from 'react';
import {
  BLADE_TIERS,
  BOSS_ARENA_CENTER,
  BOSS_ORDER,
  BOSSES,
  CART_CAPACITY,
  COMBAT_SKILLS,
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
  type CombatSkillKey,
  type TreatProductKey,
} from '../game/config';
import { getBladeDamage, getCrateCount, getPayoutMultiplier, isTreatCrate, type GameState } from '../game/engine';
import type { InteractTarget } from '../game/world3d';

export type ModalKind =
  | null
  | 'seedShop'
  | 'upgrades'
  | 'juicer'
  | 'worldStore'
  | 'trade'
  | 'bossArena';

export type WorldStoreTab = 'weather' | 'consumables' | 'pets' | 'land';

interface GameHUDProps {
  state: GameState;
  phase: 'playing' | 'paused';
  muted: boolean;
  activeModal: ModalKind;
  worldTab: WorldStoreTab;
  nearbyTarget: InteractTarget | null;
  toastVisible: boolean;
  playerPos?: [number, number];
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
  onUpgradeBlade: () => void;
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
  onAttackBasic: () => void;
  onUseSkill: (skillKey: CombatSkillKey) => void;
  onSummonBoss: (bossId: string) => void;
  onWarpBossArena: () => void;
}

const TIER_BADGE: Record<string, { bg: string; fg: string }> = {
  Common: { bg: '#e6f3ea', fg: '#1d6342' },
  Uncommon: { bg: '#e4f0fa', fg: '#235a87' },
  Rare: { bg: '#f1e8f8', fg: '#68368f' },
  Epic: { bg: '#faeee2', fg: '#9c4e18' },
  Legendary: { bg: '#f8f0d8', fg: '#855c12' },
};

const PANEL_STYLE: React.CSSProperties = {
  backgroundColor: 'rgba(250, 248, 243, 0.95)',
  border: '1px solid rgba(24, 36, 29, 0.14)',
  boxShadow: '0 10px 28px rgba(17, 29, 23, 0.12)',
};

const MODAL_STYLE: React.CSSProperties = {
  backgroundColor: '#faf8f3',
  border: '1px solid rgba(24, 36, 29, 0.16)',
  boxShadow: '0 24px 60px rgba(15, 25, 20, 0.28)',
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
  playerPos,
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
  onUpgradeBlade,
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
  onAttackBasic,
  onUseSkill,
  onSummonBoss,
  onWarpBossArena,
}) => {
  const [tradeInput, setTradeInput] = useState<string>('50');
  const [hudHidden, setHudHidden] = useState(false);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.code === 'KeyH' && !activeModal && phase === 'playing') {
        setHudHidden((v) => !v);
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [activeModal, phase]);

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

  const distToCitadel = playerPos
    ? Math.hypot(playerPos[0] - BOSS_ARENA_CENTER[0], playerPos[1] - BOSS_ARENA_CENTER[2])
    : 999;
  const inBossZone =
    distToCitadel <= 26 ||
    nearbyTarget?.kind === 'boss' ||
    nearbyTarget?.kind === 'bossAltar' ||
    (state.boss.active && state.boss.hp < state.boss.maxHp);
  const currentBossCfg = BOSSES[state.boss.id] ?? BOSSES.crystal_golem;
  const shieldLeft = Math.max(0, state.shieldUntil - state.elapsed);
  const currentBladeTier = BLADE_TIERS[Math.max(0, Math.min(BLADE_TIERS.length - 1, state.bladeLevel - 1))];
  const nextBladeTier = BLADE_TIERS[state.bladeLevel];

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
          const mut = plot.mutation !== 'Normal' ? ` · ${plot.mutation}` : '';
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
          : '[E] Sky Juicer (Harvest Crops First)';
      case 'cart':
        if (state.cartDelivering) return 'Cart Driving Across Rainbow Bridge...';
        return state.cartItems.length > 0
          ? `[E] Drive Cart to Cloud Market (${state.cartItems.length}/${CART_CAPACITY})`
          : '[E] Load Crates into Delivery Cart';
      case 'worldStore':
        return '[E] Open World Store';
      case 'trade':
        return '[E] Trade with Maya';
      case 'boss':
        return state.boss.active
          ? `[E / F] Strike ${currentBossCfg.name}`
          : '[E] Open Boss Citadel Altar';
      case 'bossAltar':
        return '[E] Open Boss Citadel Altar';
    }
  }, [nearbyTarget, state.plots, state.cartDelivering, state.cartItems.length, state.boss.active, currentBossCfg.name, selectedSeedCount, state.selectedSeed, rawCrateCount]);

  if (hudHidden && phase === 'playing' && !activeModal) {
    return (
      <div className="fixed top-4 right-4 z-20 pointer-events-auto select-none">
        <button
          type="button"
          onClick={() => setHudHidden(false)}
          className="cursor-pointer rounded-xl px-3.5 py-2 text-xs font-semibold text-[#18241d] transition-colors hover:bg-white"
          style={PANEL_STYLE}
        >
          Show HUD [H]
        </button>
      </div>
    );
  }

  return (
    <div className="fixed inset-0 z-20 pointer-events-none flex flex-col justify-between p-3.5 sm:p-4 select-none">
      {/* ── Top Bar ── */}
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div
          className="pointer-events-auto flex flex-wrap items-center gap-4 rounded-xl px-4 py-2.5"
          style={PANEL_STYLE}
        >
          <div>
            <div className="text-[10px] font-semibold uppercase tracking-widest text-[#68776e]">Coins</div>
            <div className="font-mono-num text-lg font-bold text-[#18241d]" data-testid="hud-coins">
              {state.coins.toLocaleString()}
            </div>
          </div>
          <div className="h-7 w-px bg-[#18241d]/10" />
          <div>
            <div className="text-[10px] font-semibold uppercase tracking-widest text-[#2b6396]">Gems</div>
            <div className="font-mono-num text-lg font-bold text-[#1e4a73]" data-testid="hud-gems">
              {state.gems.toLocaleString()}
            </div>
          </div>
          <div className="h-7 w-px bg-[#18241d]/10" />
          <button
            type="button"
            onClick={onCycleSeed}
            className="cursor-pointer text-left rounded-lg px-2 py-0.5 transition-colors hover:bg-[#1d6342]/8"
            title="Click to cycle owned seeds or open Seed Shop"
          >
            <div className="text-[10px] font-semibold uppercase tracking-widest text-[#1d6342]">Active Seed</div>
            <div className="text-sm font-semibold text-[#18241d]">
              {state.selectedSeed} <span className="font-mono-num text-[#1d6342]">×{selectedSeedCount}</span>
            </div>
          </button>
          <div className="h-7 w-px bg-[#18241d]/10" />
          <div>
            <div className="text-[10px] font-semibold uppercase tracking-widest text-[#68776e]">Storage / Cart</div>
            <div className="font-mono-num text-sm font-semibold text-[#18241d]">
              {crateCount} stored · {state.cartItems.length}/{CART_CAPACITY} cart
            </div>
          </div>
          <div className="h-7 w-px bg-[#18241d]/10" />
          <div>
            <div className="text-[10px] font-semibold uppercase tracking-widest text-[#6e4691]">Ascension</div>
            <div className="font-mono-num text-sm font-semibold text-[#4f2d6e]" data-testid="hud-rebirths">
              #{state.rebirths} (×{(1 + state.rebirths * REBIRTH_MULTIPLIER_PER_LEVEL).toFixed(2)})
            </div>
          </div>
          <div className="h-7 w-px bg-[#18241d]/10" />
          <div className="min-w-[84px]">
            <div className="flex items-center justify-between text-[10px] font-semibold uppercase tracking-widest text-[#9e3333]">
              <span>HP</span>
              {shieldLeft > 0 && <span className="text-[#0e7490]">AEGIS</span>}
            </div>
            <div className="mt-0.5 flex items-center gap-1.5">
              <div className="h-2 w-16 overflow-hidden rounded-full bg-[#18241d]/12">
                <div
                  className="h-full transition-all"
                  style={{
                    width: `${Math.max(0, Math.min(100, (state.playerHp / state.playerMaxHp) * 100))}%`,
                    backgroundColor: shieldLeft > 0 ? '#14b8a6' : '#dc2626',
                  }}
                />
              </div>
              <span className="font-mono-num text-xs font-bold text-[#18241d]" data-testid="hud-hp">
                {Math.ceil(state.playerHp)}
              </span>
            </div>
          </div>
        </div>

        {/* Center Status / Weather / Boss Raid Bar / Event Toast */}
        <div className="flex flex-col items-center gap-2">
          <div
            className="pointer-events-auto flex items-center gap-2.5 rounded-xl px-4 py-2"
            style={PANEL_STYLE}
          >
            <span className="inline-block h-2 w-2 rounded-full bg-[#1d6342]" />
            <span className="text-xs font-semibold tracking-wide text-[#2d3c33]">
              {state.weatherType === 'None'
                ? 'Clear Conservatory Skies'
                : `${state.weatherType} · ${formatTime(state.weatherRemaining)}`}
            </span>
            {state.comboMultiplier > 1 && (
              <span className="font-mono-num rounded-md bg-[#f6ecd2] px-2 py-0.5 text-[11px] font-bold text-[#7c5616] border border-[#d6b36b]">
                Combo ×{state.comboMultiplier.toFixed(2)}
              </span>
            )}
            {payoutMult > 1 && (
              <span className="font-mono-num rounded-md bg-[#e4f3e9] px-2 py-0.5 text-[11px] font-bold text-[#1d6342] border border-[#96cfa9]">
                Boost ×{payoutMult.toFixed(2)}
              </span>
            )}
          </div>

          {inBossZone && (
            <div
              className="pointer-events-auto w-72 sm:w-88 rounded-xl px-4 py-2.5"
              style={{
                backgroundColor: state.boss.phase2 ? 'rgba(54, 18, 28, 0.94)' : 'rgba(20, 26, 36, 0.92)',
                border: `1px solid ${state.boss.phase2 ? 'rgba(255, 118, 87, 0.65)' : 'rgba(86, 228, 255, 0.35)'}`,
                boxShadow: '0 10px 26px rgba(8, 12, 20, 0.35)',
              }}
              data-testid="boss-hud-bar"
            >
              {state.boss.active ? (
                <>
                  <div className="flex items-center justify-between gap-2 text-xs font-bold text-white">
                    <span className="truncate">
                      {currentBossCfg.name}
                      {state.boss.phase2 ? ' · PHASE 2 ENRAGE' : ''}
                    </span>
                    <span className="font-mono-num text-[#7cecff]">
                      {Math.ceil(state.boss.hp)} / {state.boss.maxHp}
                    </span>
                  </div>
                  <div className="mt-1.5 h-2.5 w-full overflow-hidden rounded-full bg-white/15">
                    <div
                      className="h-full transition-all"
                      style={{
                        width: `${Math.max(0, Math.min(100, (state.boss.hp / state.boss.maxHp) * 100))}%`,
                        backgroundColor: state.boss.phase2 ? '#f97316' : currentBossCfg.coreColor,
                      }}
                    />
                  </div>
                  {state.boss.telegraph && (
                    <div className="mt-1.5 rounded-lg bg-[#f97316]/25 px-2.5 py-1 text-center text-[11px] font-bold tracking-wide text-[#ffd2a6]">
                      {state.boss.telegraph.label}
                    </div>
                  )}
                </>
              ) : (
                <div className="flex items-center justify-between text-xs font-semibold text-white/90">
                  <span>Citadel Clear · Next Boss in {Math.max(1, Math.ceil(state.boss.respawnIn))}s</span>
                  <button
                    type="button"
                    onClick={() => onOpenModal('bossArena')}
                    className="cursor-pointer rounded-md bg-[#38bdf8] px-2.5 py-0.5 text-[11px] font-bold text-[#0c1926]"
                  >
                    Summon
                  </button>
                </div>
              )}
            </div>
          )}

          {toastVisible && state.lastEvent && (
            <div
              className="rounded-xl px-4 py-1.5 text-xs font-semibold shadow-md"
              style={{
                backgroundColor:
                  state.lastEvent.kind === 'Warning'
                    ? '#fdf4e6'
                    : state.lastEvent.kind === 'Success'
                      ? '#eaf5ee'
                      : '#edf4fb',
                border: `1px solid ${
                  state.lastEvent.kind === 'Warning'
                    ? '#d9a456'
                    : state.lastEvent.kind === 'Success'
                      ? '#77ba91'
                      : '#7eb2de'
                }`,
                color: '#18241d',
              }}
            >
              {state.lastEvent.text}
            </div>
          )}
        </div>

        {/* Right Controls */}
        <div className="pointer-events-auto flex items-center gap-1.5">
          <button
            type="button"
            onClick={() => setHudHidden(true)}
            className="cursor-pointer rounded-xl px-3 py-2 text-xs font-semibold text-[#53635a] transition-colors hover:bg-white hover:text-[#18241d]"
            style={PANEL_STYLE}
            title="Hide HUD (H)"
          >
            Hide [H]
          </button>
          <button
            type="button"
            onClick={onToggleMute}
            className="cursor-pointer rounded-xl px-3 py-2 text-xs font-semibold text-[#18241d] transition-colors hover:bg-white"
            style={PANEL_STYLE}
            title="Toggle sound (M)"
          >
            {muted ? 'Muted [M]' : 'Audio [M]'}
          </button>
          <button
            type="button"
            onClick={onTogglePause}
            className="cursor-pointer rounded-xl px-3 py-2 text-xs font-semibold text-[#18241d] transition-colors hover:bg-white"
            style={PANEL_STYLE}
            title="Pause (P)"
          >
            Pause [P]
          </button>
        </div>
      </div>

      {/* ── Center Modals ── */}
      {phase === 'paused' && (
        <div className="pointer-events-auto fixed inset-0 z-40 flex items-center justify-center bg-[#0f1a14]/45 p-4">
          <div className="w-full max-w-sm rounded-2xl p-6 text-center" style={MODAL_STYLE}>
            <h2 className="font-display text-2xl font-bold text-[#18241d]">Greenhouse Paused</h2>
            <p className="mt-1 text-sm text-[#53635a]">Your sky sanctuary is resting safely.</p>
            <div className="mt-5 flex flex-col gap-2.5">
              <button
                type="button"
                onClick={onTogglePause}
                className="cursor-pointer rounded-xl bg-[#1d6342] py-2.5 text-sm font-semibold text-white transition-colors hover:bg-[#175035]"
              >
                Resume Playing
              </button>
              <button
                type="button"
                onClick={onRestart}
                className="cursor-pointer rounded-xl border border-[#18241d]/15 bg-white py-2.5 text-sm font-semibold text-[#18241d] transition-colors hover:bg-[#f2efe8]"
              >
                Restart Island
              </button>
              <button
                type="button"
                onClick={onReturnToTitle}
                className="cursor-pointer rounded-xl border border-[#18241d]/15 bg-[#f3efe6] py-2.5 text-sm font-semibold text-[#53635a] transition-colors hover:bg-[#eae4d7]"
              >
                Back to Title
              </button>
            </div>
          </div>
        </div>
      )}

      {phase === 'playing' && activeModal === 'seedShop' && (
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-[#0f1a14]/40 p-4">
          <div className="flex max-h-[82vh] w-full max-w-3xl flex-col rounded-2xl" style={MODAL_STYLE}>
            <div className="flex items-center justify-between border-b border-[#18241d]/12 px-6 py-4">
              <div>
                <h2 className="font-display text-xl font-bold text-[#18241d]">Sky Seed Conservatory</h2>
                <div className="mt-0.5 text-xs font-medium text-[#53635a]">
                  Balance: <span className="font-mono-num font-semibold text-[#18241d]">{state.coins.toLocaleString()}c</span> &nbsp;·&nbsp; Next restock in{' '}
                  <span className="font-mono-num font-semibold text-[#18241d]">{formatTime(state.nextRestockIn)}</span>
                </div>
              </div>
              <button
                type="button"
                onClick={() => onOpenModal(null)}
                className="cursor-pointer rounded-lg border border-[#18241d]/15 bg-white px-3.5 py-1.5 text-xs font-semibold text-[#18241d] transition-colors hover:bg-[#f1ede4]"
              >
                Close
              </button>
            </div>

            {ownedSeedsList.length > 0 && (
              <div className="flex flex-wrap items-center gap-2 border-b border-[#18241d]/10 bg-[#f3efe6] px-6 py-2.5">
                <span className="text-[11px] font-semibold uppercase tracking-wider text-[#53635a]">Seed Satchel</span>
                {ownedSeedsList.map(([name, count]) => {
                  const selected = state.selectedSeed === name;
                  return (
                    <button
                      key={name}
                      type="button"
                      onClick={() => onSelectSeed(name)}
                      className="cursor-pointer rounded-lg px-2.5 py-1 text-xs font-semibold transition-colors"
                      style={{
                        backgroundColor: selected ? '#1d6342' : '#ffffff',
                        color: selected ? '#ffffff' : '#18241d',
                        border: `1px solid ${selected ? '#1d6342' : 'rgba(24,36,29,0.16)'}`,
                      }}
                    >
                      {name} ×{count}
                    </button>
                  );
                })}
              </div>
            )}

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 overflow-y-auto p-6">
              {CROPS.map((crop) => {
                const stock = state.shopStock[crop.name] ?? 0;
                const canAfford = state.coins >= crop.seedCost;
                const owned = state.seedInventory[crop.name] ?? 0;
                const tier = TIER_BADGE[crop.tier] ?? { bg: '#eceae4', fg: '#333' };
                return (
                  <div
                    key={crop.name}
                    className="flex items-center justify-between gap-3 rounded-xl border border-[#18241d]/12 bg-white p-3.5"
                  >
                    <div className="min-w-0">
                      <div className="flex items-center gap-2">
                        <span
                          className="inline-block h-3 w-3 shrink-0 rounded-full border border-black/15"
                          style={{ backgroundColor: crop.color }}
                        />
                        <span className="font-semibold text-sm text-[#18241d] truncate">
                          {crop.name}
                        </span>
                        <span
                          className="rounded px-1.5 py-0.5 text-[10px] font-semibold"
                          style={{ backgroundColor: tier.bg, color: tier.fg }}
                        >
                          {crop.tier}
                        </span>
                        {owned > 0 && (
                          <span className="rounded bg-[#edf5ef] px-1.5 py-0.5 font-mono-num text-[10px] font-semibold text-[#1d6342]">
                            Bag ×{owned}
                          </span>
                        )}
                      </div>
                      <div className="mt-1 text-[11px] text-[#53635a] font-mono-num">
                        Grow {crop.growTime}s · Sell {crop.sellValue}c · Stock {stock}
                      </div>
                    </div>
                    <button
                      type="button"
                      disabled={stock <= 0 || !canAfford}
                      onClick={() => onBuySeed(crop.name)}
                      className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white transition-colors disabled:cursor-not-allowed disabled:opacity-45"
                      style={{
                        backgroundColor: stock > 0 && canAfford ? '#1d6342' : '#96a19a',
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
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-[#0f1a14]/40 p-4">
          <div className="flex max-h-[82vh] w-full max-w-lg flex-col rounded-2xl" style={MODAL_STYLE}>
            <div className="flex items-center justify-between border-b border-[#18241d]/12 px-6 py-4">
              <h2 className="font-display text-xl font-bold text-[#18241d]">Tool Upgrades &amp; Ascension</h2>
              <button
                type="button"
                onClick={() => onOpenModal(null)}
                className="cursor-pointer rounded-lg border border-[#18241d]/15 bg-white px-3.5 py-1.5 text-xs font-semibold text-[#18241d] hover:bg-[#f1ede4]"
              >
                Close
              </button>
            </div>
            <div className="space-y-3 overflow-y-auto p-6">
              {(['wateringCan', 'harvestBasket'] as const).map((kind) => {
                const tool = TOOLS[kind];
                const level = kind === 'wateringCan' ? state.toolLevel : state.basketLevel;
                const currentTier = tool.tiers[level - 1];
                const nextTier = tool.tiers[level];
                const canAfford = nextTier ? state.coins >= nextTier.cost : false;
                return (
                  <div
                    key={kind}
                    className="flex items-center justify-between gap-4 rounded-xl border border-[#18241d]/12 bg-white p-4"
                  >
                    <div>
                      <div className="text-sm font-bold text-[#18241d]">
                        {tool.name} <span className="font-medium text-[#53635a]">({currentTier?.name ?? 'Starter'})</span>
                      </div>
                      <div className="mt-0.5 text-xs text-[#53635a]">
                        {kind === 'wateringCan'
                          ? 'Tier 2+ splashes neighboring plots when watering.'
                          : 'Tier 2+ harvests adjacent mature plots together.'}
                      </div>
                    </div>
                    {nextTier ? (
                      <button
                        type="button"
                        disabled={!canAfford}
                        onClick={() => onUpgradeTool(kind)}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-45"
                        style={{ backgroundColor: canAfford ? '#234c6b' : '#96a19a' }}
                      >
                        Upgrade {nextTier.name} ({nextTier.cost}c)
                      </button>
                    ) : (
                      <span className="rounded-lg bg-[#e4f3e9] px-3 py-1.5 text-xs font-semibold text-[#1d6342]">
                        Max Tier
                      </span>
                    )}
                  </div>
                );
              })}

              {(() => {
                const canAfford = nextBladeTier ? state.coins >= nextBladeTier.cost : false;
                return (
                  <div className="flex items-center justify-between gap-4 rounded-xl border border-[#0284c7]/25 bg-[#f0f9ff] p-4">
                    <div>
                      <div className="text-sm font-bold text-[#0c4a6e]">
                        Celestial Sky Blade <span className="font-medium text-[#0369a1]">({currentBladeTier?.name})</span>
                      </div>
                      <div className="mt-0.5 text-xs text-[#0369a1]">
                        Base Combat DMG: <span className="font-mono-num font-bold">{getBladeDamage(state.bladeLevel)}</span> · Powers Crescent Slash &amp; Starfall.
                      </div>
                    </div>
                    {nextBladeTier ? (
                      <button
                        type="button"
                        disabled={!canAfford}
                        onClick={onUpgradeBlade}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-45"
                        style={{ backgroundColor: canAfford ? '#0284c7' : '#96a19a' }}
                      >
                        Forge {nextBladeTier.name} ({nextBladeTier.cost}c)
                      </button>
                    ) : (
                      <span className="rounded-lg bg-[#e0f2fe] px-3 py-1.5 text-xs font-semibold text-[#0369a1]">
                        Omega Max
                      </span>
                    )}
                  </div>
                );
              })()}

              {(() => {
                const nextIdx = state.unlockedExtraPlots;
                const hasMore = nextIdx < EXTRA_PLOT_COSTS.length;
                const nextCost = hasMore ? EXTRA_PLOT_COSTS[nextIdx] : 0;
                const canAfford = hasMore && state.coins >= nextCost;
                return (
                  <div className="flex items-center justify-between gap-4 rounded-xl border border-[#18241d]/12 bg-white p-4">
                    <div>
                      <div className="text-sm font-bold text-[#18241d]">
                        Extra Greenhouse Plots <span className="font-mono-num text-[#53635a]">({state.plots.length}/8)</span>
                      </div>
                      <div className="mt-0.5 text-xs text-[#53635a]">
                        Add Plot {PLOT_POSITIONS.length + 1} &amp; Plot {PLOT_POSITIONS.length + 2} along the conservatory wings.
                      </div>
                    </div>
                    {hasMore ? (
                      <button
                        type="button"
                        disabled={!canAfford}
                        onClick={onBuyExtraPlot}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-45"
                        style={{ backgroundColor: canAfford ? '#1d6342' : '#96a19a' }}
                      >
                        Unlock Plot {state.plots.length + 1} ({nextCost.toLocaleString()}c)
                      </button>
                    ) : (
                      <span className="rounded-lg bg-[#e4f3e9] px-3 py-1.5 text-xs font-semibold text-[#1d6342]">
                        8/8 Unlocked
                      </span>
                    )}
                  </div>
                );
              })()}

              {(() => {
                const canRebirth = state.coins >= REBIRTH_COST;
                const nextPct = Math.round((state.rebirths + 1) * REBIRTH_MULTIPLIER_PER_LEVEL * 100);
                return (
                  <div className="flex items-center justify-between gap-4 rounded-xl border border-[#8e63b0]/30 bg-[#f7f2fb] p-4">
                    <div>
                      <div className="text-sm font-bold text-[#442360]">
                        Sky Ascension (Rebirth #{state.rebirths + 1})
                      </div>
                      <div className="mt-0.5 text-xs text-[#644185]">
                        Invest {REBIRTH_COST.toLocaleString()}c to permanently raise all coin payouts to +{nextPct}%.
                      </div>
                    </div>
                    <button
                      type="button"
                      disabled={!canRebirth}
                      onClick={onRebirth}
                      className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-45"
                      style={{ backgroundColor: canRebirth ? '#68368f' : '#96a19a' }}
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
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-[#0f1a14]/40 p-4">
          <div className="w-full max-w-md rounded-2xl" style={MODAL_STYLE}>
            <div className="flex items-center justify-between border-b border-[#18241d]/12 px-6 py-4">
              <div>
                <h2 className="font-display text-xl font-bold text-[#18241d]">Sky Juicer Press</h2>
                <div className="font-mono-num mt-0.5 text-xs font-medium text-[#53635a]">
                  Raw Crates: {rawCrateCount} · Sky Jam: {skyJamCount} · Star Cake: {starCakeCount}
                </div>
              </div>
              <button
                type="button"
                onClick={() => onOpenModal(null)}
                className="cursor-pointer rounded-lg border border-[#18241d]/15 bg-white px-3.5 py-1.5 text-xs font-semibold text-[#18241d] hover:bg-[#f1ede4]"
              >
                Close
              </button>
            </div>
            <div className="space-y-3 p-6">
              {rawCrateCount <= 0 && (
                <div className="rounded-xl border border-[#d6b36b] bg-[#fbf4e4] px-3.5 py-2.5 text-xs font-medium text-[#6e4d12]">
                  Harvest mature crops first to gather raw crop crates for pressing.
                </div>
              )}
              {(['SkyJam', 'StarCake'] as const).map((productKey) => {
                const info = TREAT_PRODUCTS[productKey];
                return (
                  <div
                    key={productKey}
                    className="flex items-center justify-between gap-3 rounded-xl border border-[#18241d]/12 bg-white p-4"
                  >
                    <div>
                      <div className="text-sm font-bold text-[#18241d]">{info.label}</div>
                      <div className="mt-0.5 text-xs text-[#53635a]">{info.description}</div>
                    </div>
                    <button
                      type="button"
                      disabled={rawCrateCount <= 0}
                      onClick={() => onJuicer(productKey)}
                      className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-45"
                      style={{
                        backgroundColor:
                          rawCrateCount > 0 ? (productKey === 'SkyJam' ? '#9c4c63' : '#b87624') : '#96a19a',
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
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-[#0f1a14]/40 p-4">
          <div className="flex max-h-[82vh] w-full max-w-3xl flex-col rounded-2xl" style={MODAL_STYLE}>
            <div className="flex items-center justify-between border-b border-[#18241d]/12 px-6 py-4">
              <div>
                <h2 className="font-display text-xl font-bold text-[#18241d]">World Store &amp; Sanctuary</h2>
                <div className="mt-0.5 text-xs font-medium text-[#53635a]">
                  Balance: <span className="font-mono-num font-semibold text-[#18241d]">{state.coins.toLocaleString()}c</span> · Weather, Boosts, Companion Flyers &amp; Sky Land
                </div>
              </div>
              <button
                type="button"
                onClick={() => onOpenModal(null)}
                className="cursor-pointer rounded-lg border border-[#18241d]/15 bg-white px-3.5 py-1.5 text-xs font-semibold text-[#18241d] hover:bg-[#f1ede4]"
              >
                Close
              </button>
            </div>

            <div className="flex flex-wrap gap-2 border-b border-[#18241d]/10 bg-[#f3efe6] px-6 py-2.5">
              {(
                [
                  ['weather', 'Weather'],
                  ['consumables', 'Consumables'],
                  ['pets', 'Flying Pets'],
                  ['land', 'Buy Land'],
                ] as const
              ).map(([tabKey, label]) => {
                const active = worldTab === tabKey;
                return (
                  <button
                    key={tabKey}
                    type="button"
                    onClick={() => onChangeWorldTab(tabKey)}
                    className="cursor-pointer rounded-lg px-3.5 py-1.5 text-xs font-semibold transition-colors"
                    style={{
                      backgroundColor: active ? '#18241d' : '#ffffff',
                      color: active ? '#ffffff' : '#18241d',
                      border: `1px solid ${active ? '#18241d' : 'rgba(24,36,29,0.16)'}`,
                    }}
                  >
                    {label}
                  </button>
                );
              })}
            </div>

            <div className="space-y-3 overflow-y-auto p-6">
              {worldTab === 'weather' &&
                WEATHER_SHOP.map((w) => {
                  const held = state.weatherTickets[w.key] ?? 0;
                  const canAfford = state.coins >= w.cost;
                  return (
                    <div
                      key={w.key}
                      className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#18241d]/12 bg-white p-3.5"
                    >
                      <div>
                        <div className="text-sm font-bold text-[#18241d]">
                          {w.label} <span className="font-mono-num text-xs font-semibold text-[#235a87]">(Held: {held})</span>
                        </div>
                        <div className="mt-0.5 text-xs text-[#53635a]">{w.description}</div>
                      </div>
                      <div className="flex items-center gap-2">
                        <button
                          type="button"
                          disabled={!canAfford}
                          onClick={() => onBuyWeather(w.key)}
                          className="cursor-pointer rounded-lg px-3.5 py-1.5 text-xs font-semibold text-white disabled:opacity-45"
                          style={{ backgroundColor: canAfford ? '#234c6b' : '#96a19a' }}
                        >
                          Buy ({w.cost}c)
                        </button>
                        <button
                          type="button"
                          disabled={held <= 0}
                          onClick={() => onActivateWeather(w.key)}
                          className="cursor-pointer rounded-lg px-3.5 py-1.5 text-xs font-semibold text-white disabled:opacity-45"
                          style={{ backgroundColor: held > 0 ? '#1d6342' : '#96a19a' }}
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
                      className="flex items-center justify-between gap-3 rounded-xl border border-[#18241d]/12 bg-white p-3.5"
                    >
                      <div>
                        <div className="text-sm font-bold text-[#18241d]">{item.label}</div>
                        <div className="mt-0.5 text-xs text-[#53635a]">{item.description}</div>
                      </div>
                      <button
                        type="button"
                        disabled={!canAfford || cdLeft > 0}
                        onClick={() => onUseConsumable(item.key)}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white disabled:opacity-45"
                        style={{ backgroundColor: canAfford && cdLeft === 0 ? '#b87624' : '#96a19a' }}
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
                      className="flex items-center justify-between gap-3 rounded-xl border border-[#18241d]/12 bg-white p-3.5"
                    >
                      <div className="flex items-center gap-3">
                        <span
                          className="inline-block h-6 w-6 rounded-full border border-black/15"
                          style={{ backgroundColor: pet.bodyColor }}
                        />
                        <div>
                          <div className="text-sm font-bold text-[#18241d]">{pet.name}</div>
                          <div className="text-xs text-[#53635a]">
                            Orbit {pet.orbitRadius}m · Altitude {pet.flightHeight}m · Speed {pet.flightSpeed}
                          </div>
                        </div>
                      </div>
                      <button
                        type="button"
                        disabled={!owned && !canAfford}
                        onClick={() => onBuyOrTogglePet(pet.key)}
                        className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white disabled:opacity-45"
                        style={{
                          backgroundColor: active
                            ? '#b87624'
                            : owned
                              ? '#1d6342'
                              : canAfford
                                ? '#68368f'
                                : '#96a19a',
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
                      className="flex items-center justify-between gap-3 rounded-xl border border-[#18241d]/12 bg-white p-3.5"
                    >
                      <div>
                        <div className="text-sm font-bold text-[#18241d]">{slot.label}</div>
                        <div className="mt-0.5 text-xs text-[#53635a]">{slot.description}</div>
                      </div>
                      {unlocked ? (
                        <span className="rounded-lg bg-[#e4f3e9] px-3 py-1.5 text-xs font-semibold text-[#1d6342]">
                          Unlocked
                        </span>
                      ) : (
                        <button
                          type="button"
                          disabled={!canAfford}
                          onClick={() => onBuyLand(slot.id)}
                          className="cursor-pointer shrink-0 rounded-lg px-3.5 py-2 text-xs font-semibold text-white disabled:opacity-45"
                          style={{ backgroundColor: canAfford ? '#1d6342' : '#96a19a' }}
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
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-[#0f1a14]/40 p-4">
          <div className="w-full max-w-md rounded-2xl" style={MODAL_STYLE}>
            <div className="flex items-center justify-between border-b border-[#18241d]/12 px-6 py-4">
              <h2 className="font-display text-xl font-bold text-[#18241d]">Co-Op Trade Post</h2>
              <button
                type="button"
                onClick={() => {
                  if (state.trade.active) onCancelTrade();
                  onOpenModal(null);
                }}
                className="cursor-pointer rounded-lg border border-[#18241d]/15 bg-white px-3.5 py-1.5 text-xs font-semibold text-[#18241d] hover:bg-[#f1ede4]"
              >
                Close
              </button>
            </div>

            {!state.trade.active ? (
              <div className="p-6 text-center space-y-4">
                <p className="text-sm leading-relaxed text-[#53635a]">
                  Exchange coins safely with your sanctuary partner <strong>Maya</strong> using symmetric mutual confirmation.
                </p>
                <button
                  type="button"
                  onClick={onStartTrade}
                  className="cursor-pointer rounded-xl bg-[#1d6342] px-6 py-2.5 text-sm font-semibold text-white transition-colors hover:bg-[#175035]"
                >
                  Open Trade with Maya
                </button>
              </div>
            ) : (
              <div className="p-6 space-y-4">
                <div className="grid grid-cols-2 gap-3">
                  <div className="rounded-xl border border-[#18241d]/12 bg-white p-3.5">
                    <div className="text-[11px] font-semibold uppercase tracking-wider text-[#53635a]">Your Offer</div>
                    <div className="font-mono-num mt-1 text-xl font-bold text-[#18241d]">
                      {state.trade.myOffer}c
                    </div>
                    <div className="mt-1 text-xs font-semibold text-[#1d6342]">
                      {state.trade.myConfirmed ? 'Confirmed' : 'Pending'}
                    </div>
                  </div>
                  <div className="rounded-xl border border-[#18241d]/12 bg-white p-3.5">
                    <div className="text-[11px] font-semibold uppercase tracking-wider text-[#53635a]">{state.trade.partnerName}</div>
                    <div className="font-mono-num mt-1 text-xl font-bold text-[#18241d]">
                      {state.trade.partnerOffer}c
                    </div>
                    <div className="mt-1 text-xs font-semibold text-[#235a87]">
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
                    className="w-28 rounded-lg border border-[#18241d]/20 bg-white px-3 py-1.5 font-mono-num text-sm font-semibold text-[#18241d]"
                  />
                  <button
                    type="button"
                    onClick={() => onSetTradeOffer(Number(tradeInput) || 0)}
                    className="cursor-pointer rounded-lg bg-[#18241d] px-3.5 py-1.5 text-xs font-semibold text-white hover:bg-[#2a3b31]"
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
                    className="cursor-pointer rounded-lg border border-[#18241d]/15 bg-white px-2.5 py-1.5 text-xs font-semibold text-[#18241d] hover:bg-[#f1ede4]"
                  >
                    100c
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      setTradeInput('0');
                      onSetTradeOffer(0);
                    }}
                    className="cursor-pointer rounded-lg border border-[#18241d]/15 bg-white px-2.5 py-1.5 text-xs font-semibold text-[#18241d] hover:bg-[#f1ede4]"
                  >
                    0
                  </button>
                </div>

                <div className="flex items-center justify-between gap-2 pt-1">
                  <button
                    type="button"
                    onClick={onCancelTrade}
                    className="cursor-pointer rounded-xl border border-[#18241d]/15 bg-[#f3efe6] px-4 py-2 text-xs font-semibold text-[#53635a] hover:bg-[#eae4d7]"
                  >
                    Cancel
                  </button>
                  <button
                    type="button"
                    onClick={onConfirmTrade}
                    className="cursor-pointer flex-1 rounded-xl px-4 py-2 text-xs font-semibold text-white"
                    style={{
                      backgroundColor:
                        state.trade.myConfirmed && state.trade.partnerConfirmed ? '#234c6b' : '#1d6342',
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

      {phase === 'playing' && activeModal === 'bossArena' && (
        <div className="pointer-events-auto fixed inset-0 z-30 flex items-center justify-center bg-[#0f1a14]/45 p-4">
          <div className="flex max-h-[84vh] w-full max-w-2xl flex-col rounded-2xl" style={MODAL_STYLE}>
            <div className="flex items-center justify-between border-b border-[#18241d]/12 px-6 py-4">
              <div>
                <h2 className="font-display text-xl font-bold text-[#18241d]">East Boss Citadel</h2>
                <div className="mt-0.5 text-xs font-medium text-[#53635a]">
                  Blade: <span className="font-semibold text-[#0c4a6e]">{currentBladeTier?.name} ({getBladeDamage(state.bladeLevel)} DMG)</span> · Bosses Defeated:{' '}
                  <span className="font-mono-num font-bold text-[#18241d]" data-testid="hud-boss-kills">{state.bossKills}</span>
                </div>
              </div>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={onWarpBossArena}
                  className="cursor-pointer rounded-lg bg-[#1e293b] px-3.5 py-1.5 text-xs font-semibold text-white transition-colors hover:bg-[#0f172a]"
                >
                  Warp Arena
                </button>
                <button
                  type="button"
                  onClick={() => onOpenModal(null)}
                  className="cursor-pointer rounded-lg border border-[#18241d]/15 bg-white px-3.5 py-1.5 text-xs font-semibold text-[#18241d] hover:bg-[#f1ede4]"
                >
                  Close
                </button>
              </div>
            </div>

            <div className="space-y-3 overflow-y-auto p-6">
              <div className="rounded-xl border border-[#0284c7]/25 bg-[#f0f9ff] px-4 py-3 text-xs text-[#0c4a6e]">
                <strong>Combat Controls:</strong> <code>[F]</code> Strike · <code>[Q]</code> Crescent Slash · <code>[R]</code> Celestial Starfall · <code>[C]</code> Aegis Dash (blocks Boss AoE) · <code>[Space]</code> Jump over Aether Nova.
              </div>

              {BOSS_ORDER.map((bossId) => {
                const cfg = BOSSES[bossId];
                const isFighting = state.boss.active && state.boss.id === bossId;
                return (
                  <div
                    key={bossId}
                    className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#18241d]/12 bg-white p-4"
                  >
                    <div className="flex items-center gap-3">
                      <span
                        className="inline-block h-7 w-7 rounded-lg border border-black/15"
                        style={{ backgroundColor: cfg.bodyColor, boxShadow: `inset 0 0 0 3px ${cfg.coreColor}` }}
                      />
                      <div>
                        <div className="flex items-center gap-2">
                          <span className="text-sm font-bold text-[#18241d]">{cfg.name}</span>
                          <span className="rounded bg-[#eef2ff] px-1.5 py-0.5 text-[10px] font-bold text-[#3730a3]">
                            {cfg.rarity}
                          </span>
                        </div>
                        <div className="mt-0.5 font-mono-num text-xs text-[#53635a]">
                          HP {cfg.maxHp.toLocaleString()} · ATK {cfg.attackDamage} · Reward +{cfg.coinReward}c / +{cfg.gemReward} Gems
                        </div>
                      </div>
                    </div>
                    <button
                      type="button"
                      disabled={state.boss.active}
                      onClick={() => {
                        onSummonBoss(bossId);
                        onWarpBossArena();
                      }}
                      className="cursor-pointer shrink-0 rounded-lg px-4 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-55"
                      style={{
                        backgroundColor: isFighting ? '#d97706' : state.boss.active ? '#96a19a' : '#b91c1c',
                      }}
                    >
                      {isFighting ? 'Fighting Now' : state.boss.active ? 'Boss Active' : 'Summon & Fight'}
                    </button>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      )}

      {/* ── Bottom Conservatory Action Dock & Combat Skill Bar ── */}
      <div className="flex flex-col items-center gap-2">
        {phase === 'playing' && nearbyTarget && nearbyLabel && !activeModal && (
          <button
            type="button"
            onClick={() => onInteractTarget(nearbyTarget)}
            className="pointer-events-auto cursor-pointer rounded-xl bg-[#1d6342] px-5 py-2 text-xs sm:text-sm font-semibold text-white shadow-md transition-transform hover:scale-[1.02] hover:bg-[#175035]"
          >
            {nearbyLabel}
          </button>
        )}

        {phase === 'playing' && inBossZone && !activeModal && (
          <div
            className="pointer-events-auto flex flex-wrap items-center justify-center gap-1.5 rounded-2xl px-3 py-2"
            style={{
              backgroundColor: 'rgba(17, 24, 39, 0.9)',
              border: '1px solid rgba(56, 189, 248, 0.35)',
              boxShadow: '0 10px 24px rgba(8, 12, 22, 0.3)',
            }}
            data-testid="combat-skill-bar"
          >
            <button
              type="button"
              onClick={onAttackBasic}
              className="cursor-pointer flex items-center gap-1.5 rounded-lg bg-[#0284c7] px-3 py-1.5 text-xs font-bold text-white transition-transform hover:scale-[1.03]"
            >
              <span className="rounded bg-black/25 px-1.5 py-0.5 font-mono-num text-[10px]">F</span>
              <span>Strike</span>
            </button>
            {(['slash', 'starfall', 'dash'] as CombatSkillKey[]).map((sk) => {
              const cfg = COMBAT_SKILLS[sk];
              const cdLeft = Math.max(0, (state.skillCooldowns[sk] ?? 0) - state.elapsed);
              const ready = cdLeft <= 0;
              return (
                <button
                  key={sk}
                  type="button"
                  disabled={!ready}
                  onClick={() => onUseSkill(sk)}
                  className="cursor-pointer flex items-center gap-1.5 rounded-lg px-3 py-1.5 text-xs font-bold text-white transition-transform hover:scale-[1.03] disabled:cursor-not-allowed disabled:opacity-60"
                  style={{
                    backgroundColor: ready ? cfg.color : '#334155',
                    color: ready && sk === 'starfall' ? '#1e293b' : '#ffffff',
                  }}
                  title={cfg.description}
                >
                  <span className="rounded bg-black/25 px-1.5 py-0.5 font-mono-num text-[10px] text-white">
                    {cfg.hotkey}
                  </span>
                  <span>{ready ? cfg.name.split(' ').slice(-1)[0] : `${cdLeft.toFixed(1)}s`}</span>
                </button>
              );
            })}
          </div>
        )}

        <div
          className="pointer-events-auto flex flex-wrap items-center justify-center gap-1.5 rounded-2xl px-3 py-2"
          style={PANEL_STYLE}
        >
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'seedShop' ? null : 'seedShop')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors"
            style={{
              backgroundColor: activeModal === 'seedShop' ? '#18241d' : '#ffffff',
              color: activeModal === 'seedShop' ? '#ffffff' : '#18241d',
              border: '1px solid rgba(24,36,29,0.14)',
            }}
          >
            Seed Shop
          </button>
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'upgrades' ? null : 'upgrades')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors"
            style={{
              backgroundColor: activeModal === 'upgrades' ? '#18241d' : '#ffffff',
              color: activeModal === 'upgrades' ? '#ffffff' : '#18241d',
              border: '1px solid rgba(24,36,29,0.14)',
            }}
          >
            Upgrades
          </button>
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'worldStore' ? null : 'worldStore', 'weather')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors"
            style={{
              backgroundColor: activeModal === 'worldStore' ? '#18241d' : '#ffffff',
              color: activeModal === 'worldStore' ? '#ffffff' : '#18241d',
              border: '1px solid rgba(24,36,29,0.14)',
            }}
          >
            World Store
          </button>
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'trade' ? null : 'trade')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors"
            style={{
              backgroundColor: activeModal === 'trade' ? '#18241d' : '#ffffff',
              color: activeModal === 'trade' ? '#ffffff' : '#18241d',
              border: '1px solid rgba(24,36,29,0.14)',
            }}
          >
            Trade (Maya)
          </button>

          <div className="mx-1 h-5 w-px bg-[#18241d]/12" />

          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'bossArena' ? null : 'bossArena')}
            className="cursor-pointer rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors"
            style={{
              backgroundColor: activeModal === 'bossArena' ? '#991b1b' : '#fef2f2',
              color: activeModal === 'bossArena' ? '#ffffff' : '#991b1b',
              border: '1px solid rgba(153,27,27,0.28)',
            }}
          >
            Boss Citadel
          </button>
          <button
            type="button"
            onClick={() => onOpenModal(activeModal === 'juicer' ? null : 'juicer')}
            className="cursor-pointer rounded-lg border border-[#9c4c63]/30 bg-[#f9eef1] px-3 py-1.5 text-xs font-semibold text-[#6e2d41] transition-colors hover:bg-[#f2dfe5]"
          >
            Sky Juicer <span className="font-mono-num">({rawCrateCount})</span>
          </button>
          <button
            type="button"
            onClick={onLoadCart}
            className="cursor-pointer rounded-lg border border-[#9e752d]/30 bg-[#f7f2e6] px-3 py-1.5 text-xs font-semibold text-[#5e4414] transition-colors hover:bg-[#efe6d2]"
          >
            Load Cart <span className="font-mono-num">({state.cartItems.length}/{CART_CAPACITY})</span>
          </button>
          <button
            type="button"
            onClick={onDeliverCart}
            disabled={state.cartDelivering}
            className="cursor-pointer rounded-lg bg-[#1d6342] px-4 py-1.5 text-xs font-semibold text-white transition-colors hover:bg-[#175035] disabled:opacity-50"
          >
            {state.cartDelivering ? 'Delivering...' : 'Deliver Cart'}
          </button>
        </div>
      </div>
    </div>
  );
};
