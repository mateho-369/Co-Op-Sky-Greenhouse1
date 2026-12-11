import { useCallback, useEffect, useRef, useState } from 'react';
import { DesignArenaHub } from './components/DesignArenaHub';
import { GameHUD, type ModalKind, type WorldStoreTab } from './components/GameHUD';
import { TitleOverlay } from './components/TitleOverlay';
import { soundSynth } from './game/audio';
import { type CombatSkillKey, type TreatProductKey } from './game/config';
import {
  activateWeatherTicket,
  attackBossBasic,
  buyExtraPlot,
  buyLand,
  buyPet,
  buySeed,
  buyWeatherTicket,
  cancelTrade,
  confirmTrade,
  createInitialGameState,
  harvestPlot,
  loadCart,
  plantSeed,
  processAtJuicer,
  rebirthPlayer,
  setTradeOffer,
  startCartDelivery,
  startTrade,
  summonBoss,
  tickSimulation,
  togglePet,
  upgradeBlade,
  upgradeTool,
  useCombatSkill,
  useConsumable,
  waterPlot,
  type GameState,
} from './game/engine';
import { mountSkyGreenhouseWorld, type InteractTarget, type WorldApi } from './game/world3d';

type Phase = 'title' | 'playing' | 'paused';

export default function App() {
  const mountRef = useRef<HTMLDivElement | null>(null);
  const stateRef = useRef<GameState>(createInitialGameState());
  const worldApiRef = useRef<WorldApi | null>(null);
  const playerPosRef = useRef<[number, number]>([0, 5.5]);
  const phaseRef = useRef<Phase>('title');
  const lastUiSyncRef = useRef<number>(0);
  const lastEventSeqRef = useRef<number>(0);

  const [phase, setPhase] = useState<Phase>(() => {
    if (typeof window !== 'undefined' && window.location.search.includes('autostart=1')) {
      phaseRef.current = 'playing';
      return 'playing';
    }
    return 'title';
  });
  const [hudState, setHudState] = useState<GameState>(() => stateRef.current);
  const [muted, setMuted] = useState<boolean>(false);
  const [showDesignArena, setShowDesignArena] = useState<boolean>(() => {
    if (typeof window !== 'undefined' && window.location.search.includes('studio=designarena')) {
      return true;
    }
    return false;
  });
  const [activeModal, setActiveModal] = useState<ModalKind>(null);
  const [worldTab, setWorldTab] = useState<WorldStoreTab>('weather');
  const [nearbyTarget, setNearbyTarget] = useState<InteractTarget | null>(null);
  const [playerPos, setPlayerPos] = useState<[number, number]>([0, 5.5]);
  const [toastVisible, setToastVisible] = useState<boolean>(false);
  const toastTimerRef = useRef<number>(0);

  const syncUiNow = useCallback((next: GameState) => {
    stateRef.current = next;
    setHudState(next);
    if (next.lastEvent && next.lastEvent.seq !== lastEventSeqRef.current) {
      lastEventSeqRef.current = next.lastEvent.seq;
      setToastVisible(true);
      window.clearTimeout(toastTimerRef.current);
      toastTimerRef.current = window.setTimeout(() => setToastVisible(false), 3200);
    }
  }, []);

  const applyAction = useCallback(
    (fn: (s: GameState) => GameState, sfx?: Parameters<typeof soundSynth.play>[0]) => {
      const prevCoins = stateRef.current.coins;
      const next = fn(stateRef.current);
      syncUiNow(next);
      if (sfx) {
        soundSynth.play(next.lastEvent?.kind === 'Warning' && next.coins === prevCoins ? 'error' : sfx);
      } else if (next.lastEvent?.kind === 'Warning') {
        soundSynth.play('error');
      }
    },
    [syncUiNow],
  );

  // Sync body dataset, phaseRef & ambient sky music
  useEffect(() => {
    phaseRef.current = phase;
    document.body.dataset.state = phase;
    if (phase === 'playing') {
      soundSynth.startMusic();
    } else {
      soundSynth.stopMusic();
    }
    return () => {
      soundSynth.stopMusic();
    };
  }, [phase]);

  const handleInteractTarget = useCallback(
    (target: InteractTarget) => {
      if (phaseRef.current !== 'playing') return;
      switch (target.kind) {
        case 'plot': {
          const cur = stateRef.current;
          const plot = cur.plots.find((p) => p.id === target.plotId);
          if (!plot) return;
          if (!plot.crop) {
            const count = cur.seedInventory[cur.selectedSeed] ?? 0;
            if (count > 0) {
              applyAction((s) => plantSeed(s, plot.id), 'plant');
            } else {
              const fallback = Object.entries(cur.seedInventory).find(([, c]) => c > 0)?.[0];
              if (fallback) {
                applyAction((s) => plantSeed({ ...s, selectedSeed: fallback }, plot.id, fallback), 'plant');
              } else {
                setActiveModal('seedShop');
                soundSynth.play('error');
              }
            }
          } else if (plot.growth < 1) {
            applyAction((s) => waterPlot(s, plot.id), 'water');
          } else {
            applyAction((s) => harvestPlot(s, plot.id), 'harvest');
          }
          break;
        }
        case 'seedShop':
          setActiveModal('seedShop');
          break;
        case 'upgrades':
          setActiveModal('upgrades');
          break;
        case 'juicer':
          setActiveModal('juicer');
          break;
        case 'cart': {
          const cur = stateRef.current;
          if (cur.cartDelivering) return;
          if (cur.cartItems.length > 0 && cur.cartItems.length >= 6) {
            applyAction(startCartDelivery, 'cashout');
          } else if (Object.values(cur.crates).some((v) => v > 0)) {
            applyAction(loadCart, 'coin');
          } else if (cur.cartItems.length > 0) {
            applyAction(startCartDelivery, 'cashout');
          } else {
            applyAction(loadCart);
          }
          break;
        }
        case 'worldStore':
          setWorldTab(target.tab === 'weather' ? 'weather' : 'pets');
          setActiveModal('worldStore');
          break;
        case 'trade':
          setActiveModal('trade');
          applyAction(startTrade);
          break;
        case 'boss':
          if (stateRef.current.boss.active) {
            applyAction((s) => attackBossBasic(s, playerPosRef.current), 'slash');
          } else {
            setActiveModal('bossArena');
          }
          break;
        case 'bossAltar':
          setActiveModal('bossArena');
          break;
      }
    },
    [applyAction],
  );

  // Keyboard shortcuts: Start (Enter/Space on Title), Pause (Escape/P), Mute (M)
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (showDesignArena) return;
      if (phaseRef.current === 'title' && (e.code === 'Enter' || e.code === 'Space')) {
        e.preventDefault();
        setPhase('playing');
        soundSynth.play('combo');
        return;
      }
      if (e.code === 'Escape') {
        if (activeModal) {
          setActiveModal(null);
          return;
        }
        if (phaseRef.current === 'playing') {
          setPhase('paused');
        } else if (phaseRef.current === 'paused') {
          setPhase('playing');
        }
        return;
      }
      if (e.code === 'KeyP') {
        if (phaseRef.current === 'playing') {
          setPhase('paused');
        } else if (phaseRef.current === 'paused') {
          setPhase('playing');
        }
        return;
      }
      if (e.code === 'KeyM') {
        setMuted((prev) => {
          const next = !prev;
          soundSynth.setMuted(next);
          return next;
        });
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [activeModal, showDesignArena]);

  // Mount Three.js scene ONCE in isolated mountRef
  useEffect(() => {
    const el = mountRef.current;
    if (!el) return;

    const cleanup = mountSkyGreenhouseWorld(el, {
      getState: () => stateRef.current,
      getPhase: () => phaseRef.current,
      onWorldReady: (api) => {
        worldApiRef.current = api;
      },
      onTick: (dt, playerCtx) => {
        playerPosRef.current = [playerCtx.x, playerCtx.z];
        const prevComplete = stateRef.current.cartDelivering;
        const prevBossKills = stateRef.current.bossKills;
        const prevSlamAt = stateRef.current.boss.lastSlamAt;
        const prevHurtAt = stateRef.current.playerHurtAt;
        const next = tickSimulation(stateRef.current, dt, Math.random, playerCtx);
        stateRef.current = next;
        if (next.bossKills > prevBossKills) {
          soundSynth.play('bossDefeat');
          setPlayerPos(playerPosRef.current);
          syncUiNow(next);
          return;
        }
        if (next.playerHurtAt !== prevHurtAt && next.playerHurtAt > 0) {
          soundSynth.play('hurt');
          syncUiNow(next);
        } else if (next.boss.lastSlamAt !== prevSlamAt && next.boss.lastSlamAt > 0) {
          soundSynth.play('bossSlam');
        }
        if (prevComplete && !next.cartDelivering) {
          soundSynth.play('cashout');
          setPlayerPos(playerPosRef.current);
          syncUiNow(next);
          return;
        }
        const now = performance.now();
        if (now - lastUiSyncRef.current >= 120) {
          lastUiSyncRef.current = now;
          setPlayerPos(playerPosRef.current);
          setHudState(next);
        }
      },
      onInteract: (target) => {
        handleInteractTarget(target);
      },
      onAttackBasic: (pos) => {
        playerPosRef.current = pos;
        const prevKills = stateRef.current.bossKills;
        applyAction((s) => attackBossBasic(s, pos), 'slash');
        if (stateRef.current.bossKills > prevKills) {
          soundSynth.play('bossDefeat');
        }
      },
      onSkill: (skillKey, pos) => {
        playerPosRef.current = pos;
        const prevKills = stateRef.current.bossKills;
        applyAction((s) => useCombatSkill(s, skillKey, pos), skillKey);
        if (stateRef.current.bossKills > prevKills) {
          soundSynth.play('bossDefeat');
        }
      },
      onNearbyChange: (target) => {
        setNearbyTarget(target);
      },
    });

    return () => {
      window.clearTimeout(toastTimerRef.current);
      worldApiRef.current = null;
      cleanup();
    };
  }, [applyAction, handleInteractTarget, syncUiNow]);

  const handleStart = () => {
    setPhase('playing');
    soundSynth.play('combo');
  };

  const handleRestart = () => {
    const fresh = createInitialGameState();
    lastEventSeqRef.current = 0;
    setActiveModal(null);
    setToastVisible(false);
    syncUiNow(fresh);
    setPhase('playing');
  };

  return (
    <div className="relative h-screen w-screen overflow-hidden bg-[#7ec8ff]">
      {/* Isolated WebGL canvas container (zero React children) */}
      <div ref={mountRef} className="absolute inset-0 h-full w-full" />

      {phase === 'title' ? (
        <TitleOverlay onStart={handleStart} onOpenDesignArena={() => setShowDesignArena(true)} />
      ) : (
        <GameHUD
          state={hudState}
          phase={phase}
          muted={muted}
          activeModal={activeModal}
          worldTab={worldTab}
          nearbyTarget={nearbyTarget}
          toastVisible={toastVisible}
          playerPos={playerPos}
          onOpenModal={(modal, tab) => {
            setActiveModal(modal);
            if (tab) setWorldTab(tab);
          }}
          onChangeWorldTab={setWorldTab}
          onToggleMute={() => {
            setMuted((prev) => {
              const next = !prev;
              soundSynth.setMuted(next);
              return next;
            });
          }}
          onTogglePause={() => setPhase((p) => (p === 'playing' ? 'paused' : 'playing'))}
          onRestart={handleRestart}
          onReturnToTitle={() => {
            setActiveModal(null);
            setPhase('title');
          }}
          onInteractTarget={handleInteractTarget}
          onSelectSeed={(cropName) => applyAction((s) => ({ ...s, selectedSeed: cropName }))}
          onCycleSeed={() => {
            const owned = Object.entries(stateRef.current.seedInventory)
              .filter(([, count]) => count > 0)
              .map(([name]) => name);
            if (owned.length <= 1) {
              setActiveModal('seedShop');
              return;
            }
            const curIdx = owned.indexOf(stateRef.current.selectedSeed);
            const nextSeed = owned[(curIdx + 1) % owned.length];
            applyAction((s) => ({ ...s, selectedSeed: nextSeed }), 'coin');
          }}
          onBuySeed={(cropName) => applyAction((s) => buySeed(s, cropName), 'purchase')}
          onUpgradeTool={(kind) => applyAction((s) => upgradeTool(s, kind), 'purchase')}
          onUpgradeBlade={() => applyAction(upgradeBlade, 'purchase')}
          onBuyExtraPlot={() => applyAction(buyExtraPlot, 'cashout')}
          onRebirth={() => applyAction(rebirthPlayer, 'combo')}
          onBuyWeather={(key) => applyAction((s) => buyWeatherTicket(s, key), 'purchase')}
          onActivateWeather={(key) => applyAction((s) => activateWeatherTicket(s, key), 'combo')}
          onUseConsumable={(key) => applyAction((s) => useConsumable(s, key), 'combo')}
          onBuyOrTogglePet={(key) =>
            applyAction(
              (s) => (s.pets[key] ? togglePet(s, key) : buyPet(s, key)),
              stateRef.current.pets[key] ? 'coin' : 'purchase',
            )
          }
          onBuyLand={(slotId) => applyAction((s) => buyLand(s, slotId), 'cashout')}
          onJuicer={(product: TreatProductKey) => applyAction((s) => processAtJuicer(s, product), 'purchase')}
          onLoadCart={() => applyAction(loadCart, 'coin')}
          onDeliverCart={() => applyAction(startCartDelivery, 'cashout')}
          onStartTrade={() => applyAction(startTrade)}
          onSetTradeOffer={(amt) => applyAction((s) => setTradeOffer(s, amt))}
          onConfirmTrade={() => {
            const wasActive = stateRef.current.trade.active;
            applyAction(confirmTrade, 'cashout');
            if (wasActive && !stateRef.current.trade.active) {
              setActiveModal(null);
            }
          }}
          onCancelTrade={() => {
            applyAction(cancelTrade);
            setActiveModal(null);
          }}
          onAttackBasic={() => {
            const prevKills = stateRef.current.bossKills;
            applyAction((s) => attackBossBasic(s, playerPosRef.current), 'slash');
            if (stateRef.current.bossKills > prevKills) {
              soundSynth.play('bossDefeat');
            }
          }}
          onUseSkill={(skillKey: CombatSkillKey) => {
            const prevKills = stateRef.current.bossKills;
            applyAction((s) => useCombatSkill(s, skillKey, playerPosRef.current), skillKey);
            if (stateRef.current.bossKills > prevKills) {
              soundSynth.play('bossDefeat');
            }
          }}
          onSummonBoss={(bossId: string) => applyAction((s) => summonBoss(s, bossId), 'bossSlam')}
          onWarpBossArena={() => {
            worldApiRef.current?.warpToBossArena();
            playerPosRef.current = [37.5, -17.0];
            setPlayerPos([37.5, -17.0]);
            setActiveModal(null);
          }}
        />
      )}
      {showDesignArena && <DesignArenaHub onClose={() => setShowDesignArena(false)} />}
    </div>
  );
}
