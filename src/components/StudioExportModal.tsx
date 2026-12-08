import React, { useState } from 'react';
import gameIconPreview from '../assets/images/sky_game_icon_1796633780811.jpg';
import thumbnailPreview from '../assets/images/sky_world_thumbnail_1796633780631.jpg';
import proDragonStudy from '../assets/images/pro_dragon_study_1796645300622.jpg';
import proCompanionLineup from '../assets/images/pro_companion_lineup_1796645301369.jpg';
import proBossTrio from '../assets/images/pro_boss_citadel_trio_1796645302177.jpg';
import proBotanicalCrops from '../assets/images/pro_botanical_crops_1796645303228.jpg';
import proOresTools from '../assets/images/pro_ores_and_tools_1796645302992.jpg';
import proSkyPalace from '../assets/images/pro_sky_palace_tiers_1796645301892.jpg';
import { RobloxCatalogView } from './RobloxCatalogView';

interface StudioExportModalProps {
  onClose: () => void;
  initialView?: 'setup' | 'showcase' | 'catalog';
}

const PASS_ITEMS = [
  { key: 'AutoWaterCan', name: 'Auto-Water Can', robux: 149 },
  { key: 'MegaHarvestBasket', name: 'Mega Harvest Basket', robux: 249 },
  { key: 'AutoCollectMagnet', name: 'Magnet Harvest Aura', robux: 299 },
  { key: 'VIPGoldenCart', name: 'VIP Golden Cart (2x Team)', robux: 349 },
  { key: 'ExtraPlotSlot', name: '+1 Sky Plot Slot', robux: 399 },
  { key: 'VIPSkyCrown', name: 'VIP Celestial Crown (BEST VALUE)', robux: 699 },
] as const;

const PRODUCT_ITEMS = [
  { key: 'TriggerRainbowRain', name: 'Server 3x Rainbow Rain', robux: 49 },
  { key: 'GemPouchSmall', name: 'Emerald Gem Pouch (+120 Gems)', robux: 69 },
  { key: 'StarterBundle', name: 'Pro Sky Starter Pack', robux: 79 },
  { key: 'StarterCoinPack', name: 'Royal Coin Chest (+5,000 Coins)', robux: 99 },
  { key: 'TriggerStarfallEvent', name: 'Server Starfall Storm', robux: 149 },
  { key: 'ServerPartyBoost', name: 'Server 2x Party Boost (15m)', robux: 199 },
  { key: 'GemVaultLarge', name: 'Royal Gem Vault (+550 Gems)', robux: 299 },
] as const;

const SHOWCASE_CARDS = [
  {
    title: 'Anatomical Dragon Lineup (Drakes & Wyrms)',
    caption: 'S-curved necks, fanged jaws, pectoral keels, two-joint phalanx bat wings, and five-segment spade tails.',
    src: proDragonStudy,
  },
  {
    title: 'Sky Companion Models (Wolf, Owl, Griffin, Phoenix, Fairy)',
    caption: 'Tailored quadruped, raptor, and sylph proportions built cleanly for Lv.1–Lv.50 flights.',
    src: proCompanionLineup,
  },
  {
    title: 'East Citadel Raid Bosses (Golem, Ignis Wyrm, Overlord)',
    caption: 'Monolithic crystal armor, roaring winged drake rigs, and spinning astrolabe void overlords.',
    src: proBossTrio,
  },
  {
    title: '20 Sculpted Botanical Crops & Trellis Pergolas',
    caption: 'Seven distinct plant architectures across terraced conservatory beds with Golden & Galaxy mutations.',
    src: proBotanicalCrops,
  },
  {
    title: 'Faceted Crystal Ore Clusters & Rank 1–25 Forged Gear',
    caption: 'Basalt-buttress ore spires plus sculpted Celestial Blade, Sky Pickaxe, Watering Can, and Harvest Basket.',
    src: proOresTools,
  },
  {
    title: 'Tier-10 Celestial Sky Palace & Courtyard Sanctuary',
    caption: 'Upgradable villas expanding from starter gazebos to observatory domes and gilded sky halos.',
    src: proSkyPalace,
  },
] as const;

export const StudioExportModal: React.FC<StudioExportModalProps> = ({ onClose, initialView = 'setup' }) => {
  const [activeView, setActiveView] = useState<'setup' | 'showcase' | 'catalog'>(initialView);
  const [groupId, setGroupId] = useState<string>('0');
  const [passIds, setPassIds] = useState<Record<string, string>>(() =>
    Object.fromEntries(PASS_ITEMS.map((p) => [p.key, '0'])),
  );
  const [productIds, setProductIds] = useState<Record<string, string>>(() =>
    Object.fromEntries(PRODUCT_ITEMS.map((p) => [p.key, '0'])),
  );
  const [copiedCmd, setCopiedCmd] = useState<string | null>(null);

  const handleCopy = (cmd: string) => {
    navigator.clipboard?.writeText(cmd).catch(() => undefined);
    setCopiedCmd(cmd);
    window.setTimeout(() => setCopiedCmd(null), 1800);
  };

  const handleDownloadConfig = () => {
    const configPayload = {
      groupId: Math.max(0, Math.floor(Number(groupId) || 0)),
      privateServerPassId: 0,
      passes: Object.fromEntries(
        PASS_ITEMS.map((item) => [
          item.key,
          {
            name: item.name,
            recommendedRobux: item.robux,
            productId: Math.max(0, Math.floor(Number(passIds[item.key]) || 0)),
          },
        ]),
      ),
      products: Object.fromEntries(
        PRODUCT_ITEMS.map((item) => [
          item.key,
          {
            name: item.name,
            recommendedRobux: item.robux,
            productId: Math.max(0, Math.floor(Number(productIds[item.key]) || 0)),
          },
        ]),
      ),
    };
    const blob = new Blob([JSON.stringify(configPayload, null, 2)], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = 'monetization.config.json';
    link.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/55 px-4 py-6 pointer-events-auto"
      role="dialog"
      aria-modal="true"
      aria-label="Roblox Studio & Rojo Launch Pack"
    >
      <div className="flex max-h-[90vh] w-full max-w-5xl flex-col overflow-hidden rounded-2xl border border-[#18241d]/15 bg-[#faf8f3] text-[#18241d] shadow-2xl">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#18241d]/12 bg-[#162820] px-6 py-4 text-[#faf8f3]">
          <div>
            <h2 className="font-display text-xl font-bold">Roblox Studio &amp; Rojo Launch Pack</h2>
            <p className="text-xs text-[#c7d6cc]">
              512×512 Icon, 16:9 Thumbnail, 6 Studio Concept Sheets, 70+ Item Catalog &amp; Rojo build
            </p>
          </div>
          <div className="flex flex-wrap items-center gap-2">
            <button
              type="button"
              onClick={() => setActiveView('setup')}
              className={`cursor-pointer whitespace-nowrap shrink-0 rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors ${
                activeView === 'setup' ? 'bg-[#e7d093] text-[#162820]' : 'bg-white/15 text-white hover:bg-white/25'
              }`}
            >
              Setup &amp; Assets
            </button>
            <button
              type="button"
              onClick={() => setActiveView('catalog')}
              className={`cursor-pointer whitespace-nowrap shrink-0 rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors ${
                activeView === 'catalog' ? 'bg-[#e7d093] text-[#162820]' : 'bg-white/15 text-white hover:bg-white/25'
              }`}
            >
              All Items &amp; Pets (70+)
            </button>
            <button
              type="button"
              onClick={() => setActiveView('showcase')}
              className={`cursor-pointer whitespace-nowrap shrink-0 rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors ${
                activeView === 'showcase' ? 'bg-[#e7d093] text-[#162820]' : 'bg-white/15 text-white hover:bg-white/25'
              }`}
            >
              Concept Sheets (6)
            </button>
            <button
              type="button"
              onClick={onClose}
              className="cursor-pointer whitespace-nowrap shrink-0 rounded-lg bg-white/15 px-3 py-1.5 text-xs font-semibold hover:bg-white/25"
            >
              Close
            </button>
          </div>
        </div>

        {activeView === 'catalog' ? (
          <RobloxCatalogView />
        ) : activeView === 'showcase' ? (
          <div className="min-h-0 flex-1 overflow-y-auto p-6">
            <div className="grid gap-4 md:grid-cols-2">
              {SHOWCASE_CARDS.map((card) => (
                <div
                  key={card.title}
                  className="flex flex-col overflow-hidden rounded-xl border border-[#18241d]/12 bg-white shadow-sm"
                >
                  <img
                    src={card.src}
                    alt={card.title}
                    referrerPolicy="no-referrer"
                    className="aspect-video w-full shrink-0 object-cover"
                  />
                  <div className="p-3.5">
                    <h3 className="text-sm font-bold text-[#18241d]">{card.title}</h3>
                    <p className="mt-1 text-xs text-[#53635a]">{card.caption}</p>
                  </div>
                </div>
              ))}
            </div>
          </div>
        ) : (
          <div className="grid gap-5 overflow-y-auto p-6 md:grid-cols-2">
            {/* Left: Visual Storefront Assets + PC Rojo Launch Commands */}
            <div className="flex flex-col gap-4">
              <div className="rounded-xl border border-[#18241d]/12 bg-white p-4 shadow-sm">
                <div className="mb-3 flex items-center justify-between">
                  <h3 className="text-sm font-bold text-[#18241d]">1. Game Icon (512×512) &amp; 16:9 Thumbnail</h3>
                  <span className="rounded-md bg-[#e8f4ec] px-2 py-0.5 text-[11px] font-semibold text-[#1d6342]">
                    Concept art · review needed
                  </span>
                </div>
                <div className="grid grid-cols-3 gap-3">
                  <div className="flex flex-col items-center gap-2">
                    <img
                      src={gameIconPreview}
                      alt="512x512 Roblox Game Icon featuring baby sky dragon and glowing crops"
                      referrerPolicy="no-referrer"
                      className="aspect-square w-full rounded-xl border border-[#18241d]/10 object-cover shadow-sm"
                    />
                    <a
                      href="/roblox-assets/roblox-game-icon-512.png"
                      download="roblox-game-icon-512.png"
                      className="w-full rounded-lg bg-[#1d6342] py-1.5 text-center text-[11px] font-semibold text-white hover:bg-[#175035]"
                    >
                      Download concept icon
                    </a>
                  </div>
                  <div className="col-span-2 flex flex-col justify-between gap-2">
                    <img
                      src={thumbnailPreview}
                      alt="16:9 Floating Sky Island Thumbnail featuring conservatory greenhouse, dragon pet, rainbow bridge, quarry and boss citadel"
                      referrerPolicy="no-referrer"
                      className="aspect-video w-full rounded-xl border border-[#18241d]/10 object-cover shadow-sm"
                    />
                    <a
                      href="/roblox-assets/roblox-thumbnail-16x9.png"
                      download="roblox-thumbnail-16x9.png"
                      className="w-full rounded-lg bg-[#183c2a] py-1.5 text-center text-[11px] font-semibold text-[#f3df9b] hover:bg-[#133022]"
                    >
                      Download concept thumbnail
                    </a>
                  </div>
                </div>
                <p className="mt-3 text-[11px] leading-relaxed text-[#7a5a2c]">
                  These are concept images, not Studio captures. Verify runtime fidelity and publication rights, then get owner approval before any Roblox upload.
                </p>
              </div>

              <div className="rounded-xl border border-[#18241d]/12 bg-[#162820] p-4 text-[#faf8f3]">
                <h3 className="text-sm font-bold text-[#e7d093]">2. Run on Your PC (Rojo or Direct Studio)</h3>
                <p className="mt-1 text-xs text-[#c7d6cc]">
                  Inside <code className="text-white">roblox-repo/</code>, double-click{' '}
                  <code className="text-[#9ee8ba]">SkyGreenhouse.rbxlx</code> directly or run Rojo:
                </p>
                <div className="mt-3 flex flex-col gap-2">
                  {[
                    'rojo build -o SkyGreenhouse.rbxlx',
                    'rojo serve',
                    'npm run apply-ids',
                  ].map((cmd) => (
                    <button
                      key={cmd}
                      type="button"
                      onClick={() => handleCopy(cmd)}
                      className="flex cursor-pointer items-center justify-between rounded-lg bg-black/30 px-3 py-2 text-left font-mono text-[11px] text-[#e7f3ec] hover:bg-black/45"
                    >
                      <span className="truncate">{cmd}</span>
                      <span className="ml-2 shrink-0 text-[10px] font-sans font-semibold text-[#e7d093]">
                        {copiedCmd === cmd ? 'Copied!' : 'Copy'}
                      </span>
                    </button>
                  ))}
                </div>
              </div>
            </div>

            {/* Right: Creator Hub ID Linker & Smart Pricing Tier Configurator */}
            <div className="flex flex-col gap-3 rounded-xl border border-[#18241d]/12 bg-white p-4 shadow-sm">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <h3 className="text-sm font-bold text-[#18241d]">3. Link Creator Hub IDs &amp; Group</h3>
                <button
                  type="button"
                  onClick={handleDownloadConfig}
                  className="cursor-pointer whitespace-nowrap rounded-lg bg-[#1d6342] px-3 py-1.5 text-xs font-semibold text-white hover:bg-[#175035]"
                >
                  Download Config JSON
                </button>
              </div>
              <p className="text-[11px] text-[#53635a]">
                Create each item in Roblox Creator Hub using these recommended Robux prices, paste their IDs here, replace{' '}
                <code>roblox-repo/monetization.config.json</code>, and run <code>npm run apply-ids</code>.
              </p>

              <label className="flex items-center justify-between rounded-lg bg-[#f3f6f2] px-3 py-2 text-xs">
                <span className="font-semibold">Roblox Group ID (+15% Coins Perk)</span>
                <input
                  type="number"
                  min={0}
                  value={groupId}
                  onChange={(e) => setGroupId(e.target.value)}
                  className="w-32 rounded border border-[#18241d]/20 bg-white px-2 py-1 text-right font-mono text-xs"
                />
              </label>

              <div className="max-h-64 space-y-2 overflow-y-auto pr-1">
                <div className="text-[11px] font-bold uppercase tracking-wider text-[#53635a]">
                  GamePasses (Recommended Tiers)
                </div>
                {PASS_ITEMS.map((item) => (
                  <div
                    key={item.key}
                    className="flex items-center justify-between rounded-lg border border-[#18241d]/10 px-2.5 py-1.5 text-xs"
                  >
                    <div className="min-w-0 pr-2">
                      <div className="truncate font-semibold">{item.name}</div>
                      <div className="text-[10px] text-[#1d6342]">Recommended: {item.robux} R$</div>
                    </div>
                    <input
                      type="number"
                      min={0}
                      value={passIds[item.key]}
                      onChange={(e) => setPassIds((prev) => ({ ...prev, [item.key]: e.target.value }))}
                      placeholder="Pass ID"
                      className="w-28 shrink-0 rounded border border-[#18241d]/20 px-2 py-1 text-right font-mono text-xs"
                    />
                  </div>
                ))}

                <div className="pt-2 text-[11px] font-bold uppercase tracking-wider text-[#53635a]">
                  Developer Products (Impulse &amp; Server Boosts)
                </div>
                {PRODUCT_ITEMS.map((item) => (
                  <div
                    key={item.key}
                    className="flex items-center justify-between rounded-lg border border-[#18241d]/10 px-2.5 py-1.5 text-xs"
                  >
                    <div className="min-w-0 pr-2">
                      <div className="truncate font-semibold">{item.name}</div>
                      <div className="text-[10px] text-[#7b5211]">Recommended: {item.robux} R$</div>
                    </div>
                    <input
                      type="number"
                      min={0}
                      value={productIds[item.key]}
                      onChange={(e) => setProductIds((prev) => ({ ...prev, [item.key]: e.target.value }))}
                      placeholder="Prod ID"
                      className="w-28 shrink-0 rounded border border-[#18241d]/20 px-2 py-1 text-right font-mono text-xs"
                    />
                  </div>
                ))}
              </div>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
