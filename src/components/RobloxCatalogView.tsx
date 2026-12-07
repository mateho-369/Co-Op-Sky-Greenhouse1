import React, { useState } from 'react';
import proDragonStudy from '../assets/images/pro_dragon_study_1796645300622.jpg';
import proCompanionLineup from '../assets/images/pro_companion_lineup_1796645301369.jpg';
import proBossTrio from '../assets/images/pro_boss_citadel_trio_1796645302177.jpg';
import proBotanicalCrops from '../assets/images/pro_botanical_crops_1796645303228.jpg';
import proOresTools from '../assets/images/pro_ores_and_tools_1796645302992.jpg';
import proSkyPalace from '../assets/images/pro_sky_palace_tiers_1796645301892.jpg';

type CategoryKey = 'all' | 'pets' | 'crops' | 'ores' | 'tools' | 'bosses' | 'houses' | 'weather' | 'shop';

const RARITY_COLOR: Record<string, string> = {
  Common: '#2d7a55',
  Uncommon: '#1d69a8',
  Rare: '#6b3ec9',
  Epic: '#a8287c',
  Legendary: '#b8710b',
  Mythic: '#b81862',
};

type CropFamily = 'blossom' | 'melon' | 'starfruit' | 'crystal' | 'grape' | 'botanical' | 'berry';

const PETS = [
  {
    key: 'fairy',
    name: 'Sky Fairy',
    species: 'fairy',
    rarity: 'Common',
    cost: 900,
    coinBonus: '+8%',
    bossDps: 14,
    wings: 5.0,
    bodyColor: '#dc96f0',
    wingColor: '#aa6ed2',
    accentColor: '#ffe09b',
    look: 'Four-winged conservatory sylph with layered gossamer butterfly wings, starlight headband halo, and drifting orb aura.',
  },
  {
    key: 'wolf',
    name: 'Crystal Sky Wolf',
    species: 'wolf',
    rarity: 'Uncommon',
    cost: 1500,
    coinBonus: '+14%',
    bossDps: 28,
    wings: 4.6,
    bodyColor: '#7abaee',
    wingColor: '#e1f4ff',
    accentColor: '#5ae8ff',
    look: 'Anatomical lupine frame with muscular chest mane, tapered muzzle, crystal dorsal ice ridges, clawed hind legs, and frosted angel wings.',
  },
  {
    key: 'owl',
    name: 'Emerald Star Owl',
    species: 'owl',
    rarity: 'Uncommon',
    cost: 2100,
    coinBonus: '+20%',
    bossDps: 40,
    wings: 6.2,
    bodyColor: '#44a66c',
    wingColor: '#eee2b6',
    accentColor: '#ffd45c',
    look: 'Horned raptor silhouette with hooked brass beak, facial eyebrow tufts, breast feather chevrons, and swept 6.2-stud primary pinion feathers.',
  },
  {
    key: 'drake',
    name: 'Night Drake',
    species: 'dragon',
    rarity: 'Rare',
    cost: 3200,
    coinBonus: '+28%',
    bossDps: 68,
    wings: 6.6,
    bodyColor: '#5c4498',
    wingColor: '#342258',
    accentColor: '#be76ff',
    look: 'Western four-limbed dragon with barrel ribcage, 3-segment S-curved neck, fanged jaw, swept twin horns, two-joint phalanx bat wings, and 5-segment spade tail.',
  },
  {
    key: 'dragon',
    name: 'Crimson Sky Dragon',
    species: 'dragon',
    rarity: 'Epic',
    cost: 5500,
    coinBonus: '+40%',
    bossDps: 115,
    wings: 7.6,
    bodyColor: '#d83e36',
    wingColor: '#80201c',
    accentColor: '#ffc648',
    look: 'Hero crimson wyrm featuring gilded pectoral keel scutes, nasal horn, fanged ember throat, glowing dorsal spine plates, and 7.6-stud membrane wings.',
  },
  {
    key: 'griffin',
    name: 'Golden Griffin',
    species: 'griffin',
    rarity: 'Epic',
    cost: 8000,
    coinBonus: '+55%',
    bossDps: 155,
    wings: 8.0,
    bodyColor: '#e4b64c',
    wingColor: '#faeec6',
    accentColor: '#ffe06e',
    look: 'Royal eagle-lion hybrid pairing raptor talons, plumed chest ruff, and hooked gold beak with tawny haunches, tufted tail, and 8.0-stud pearl wings.',
  },
  {
    key: 'phoenix',
    name: 'Solar Phoenix',
    species: 'phoenix',
    rarity: 'Legendary',
    cost: 14000,
    coinBonus: '+80%',
    bossDps: 230,
    wings: 8.2,
    bodyColor: '#ff7a26',
    wingColor: '#ffce44',
    accentColor: '#fff5a0',
    look: 'Streamlined solar firebird with three-plume tail ribbons, blazing crest feathers, and stepped golden flame pinion feathers.',
  },
  {
    key: 'void_dragon',
    name: 'Aether Void Wyrm',
    species: 'dragon',
    rarity: 'Mythic',
    cost: 30000,
    coinBonus: '+125%',
    bossDps: 420,
    wings: 9.2,
    bodyColor: '#30245e',
    wingColor: '#8e4af8',
    accentColor: '#6ef5ff',
    look: 'Elder abyssal dragon wearing an orbiting cyan Neon Aether Crown behind swept horns, armored tail spade, and 9.2-stud void membranes.',
  },
] as const;

const CROPS: readonly {
  name: string;
  rarity: string;
  seedCost: number;
  growTime: number;
  sellValue: number;
  color: string;
  family: CropFamily;
}[] = [
  { name: 'Sunberry', rarity: 'Common', seedCost: 10, growTime: 15, sellValue: 40, color: '#ffd700', family: 'berry' },
  { name: 'Glowmelon', rarity: 'Common', seedCost: 20, growTime: 25, sellValue: 90, color: '#78ff8c', family: 'melon' },
  { name: 'Cloudpuff', rarity: 'Common', seedCost: 25, growTime: 30, sellValue: 110, color: '#c8b4ff', family: 'berry' },
  { name: 'Honeydew', rarity: 'Common', seedCost: 35, growTime: 40, sellValue: 160, color: '#b4ffaa', family: 'melon' },
  { name: 'Moonbean', rarity: 'Uncommon', seedCost: 50, growTime: 55, sellValue: 240, color: '#bedcff', family: 'berry' },
  { name: 'Starberry', rarity: 'Uncommon', seedCost: 55, growTime: 60, sellValue: 280, color: '#ffe66e', family: 'berry' },
  { name: 'Mintleaf', rarity: 'Uncommon', seedCost: 65, growTime: 70, sellValue: 340, color: '#6ee6a0', family: 'botanical' },
  { name: 'Starfruit', rarity: 'Rare', seedCost: 80, growTime: 75, sellValue: 420, color: '#ffff78', family: 'starfruit' },
  { name: 'RainbowRose', rarity: 'Rare', seedCost: 100, growTime: 90, sellValue: 600, color: '#ff78c8', family: 'blossom' },
  { name: 'Dragonpeach', rarity: 'Rare', seedCost: 120, growTime: 100, sellValue: 720, color: '#ff785a', family: 'botanical' },
  { name: 'Firebloom', rarity: 'Rare', seedCost: 140, growTime: 110, sellValue: 850, color: '#ff8c3c', family: 'blossom' },
  { name: 'Icepetal', rarity: 'Rare', seedCost: 160, growTime: 120, sellValue: 980, color: '#aae6ff', family: 'blossom' },
  { name: 'Crystalvine', rarity: 'Epic', seedCost: 200, growTime: 140, sellValue: 1200, color: '#96f0ff', family: 'crystal' },
  { name: 'Goldsnap', rarity: 'Epic', seedCost: 240, growTime: 160, sellValue: 1500, color: '#ffd75a', family: 'crystal' },
  { name: 'Shadowroot', rarity: 'Epic', seedCost: 280, growTime: 180, sellValue: 1800, color: '#8f72cf', family: 'crystal' },
  { name: 'Stardustmelon', rarity: 'Legendary', seedCost: 340, growTime: 210, sellValue: 2400, color: '#c8aaff', family: 'melon' },
  { name: 'Moonglow', rarity: 'Legendary', seedCost: 400, growTime: 240, sellValue: 2900, color: '#dcf0ff', family: 'blossom' },
  { name: 'Sunfire', rarity: 'Legendary', seedCost: 480, growTime: 270, sellValue: 3500, color: '#ffb43c', family: 'blossom' },
  { name: 'Cosmosflower', rarity: 'Legendary', seedCost: 560, growTime: 300, sellValue: 4200, color: '#be78ff', family: 'blossom' },
  { name: 'Galaxygrape', rarity: 'Legendary', seedCost: 680, growTime: 350, sellValue: 5200, color: '#a064dc', family: 'grape' },
];

const ORES = [
  { name: 'Sky Copper', rarity: 'Common', hp: 45, value: 28, minTier: 1, respawn: '7s', color: '#d6844a', mat: 'Basalt buttress mound pierced by 6 beveled warm copper crystal shafts' },
  { name: 'Sunstone Amber', rarity: 'Uncommon', hp: 140, value: 85, minTier: 2, respawn: '9s', color: '#ffc648', mat: 'Faceted golden-amber quartz spire cluster with warm radial light' },
  { name: 'Star Crystal', rarity: 'Rare', hp: 420, value: 240, minTier: 4, respawn: '11s', color: '#76e0ff', mat: 'Translucent cyan glass-and-neon hexagonal crystal cluster' },
  { name: 'Azure Mithril', rarity: 'Epic', hp: 1200, value: 680, minTier: 7, respawn: '13s', color: '#6098ff', mat: 'Deep-cobalt metallic spires rising from sloped slate buttresses' },
  { name: 'Void Obsidian', rarity: 'Legendary', hp: 3600, value: 1900, minTier: 10, respawn: '15s', color: '#ac5cff', mat: 'Dark obsidian core flanked by violet plasma pyramidal needles' },
  { name: 'Aetherium Core', rarity: 'Mythic', hp: 10000, value: 5400, minTier: 13, respawn: '18s', color: '#ff6ec4', mat: 'Radiant rose-magenta crystalline crown glowing atop fractured basalt' },
  { name: 'Guardian Core', rarity: 'Mythic', hp: 0, value: 9000, minTier: 99, respawn: 'Boss Drop', color: '#ffe060', mat: 'Faceted Citadel raid trophy orb pulsed with sovereign rune light' },
] as const;

const FORGE_RECIPES = [
  { name: 'Botanical Growth Elixir', rarity: 'Uncommon', cost: 120, req: '3 Sky Copper + 2 Sunstone', effect: 'Surges all planted crops by +60% growth & waters them.' },
  { name: 'Mythic Pet Core', rarity: 'Rare', cost: 350, req: '3 Sunstone + 2 Star Crystal', effect: 'Levels up your active Pet by +1 Lv (up to MAX Lv.50).' },
  { name: 'Starlight Pick Charm', rarity: 'Rare', cost: 800, req: '5 Sky Copper + 4 Star Crystal', effect: 'Permanent Relic: +70% Pickaxe Mining Damage.' },
  { name: 'Emerald Harvest Relic', rarity: 'Epic', cost: 1800, req: '5 Sunstone + 3 Azure Mithril', effect: 'Permanent Relic: +65% Crop Coins & +20% Mutation Luck.' },
  { name: 'Dragonbane Charm', rarity: 'Legendary', cost: 4200, req: '4 Azure Mithril + 3 Void Obsidian', effect: 'Permanent Relic: +85% Blade Damage vs Citadel Bosses.' },
  { name: 'Celestial Pro Crown', rarity: 'Mythic', cost: 15000, req: '5 Void Obsidian + 3 Aetherium + 2 Guardian Core', effect: 'Ultimate Relic: +125% Coins, +125% Mining & +125% Boss Damage.' },
] as const;

const TOOL_LINES = [
  {
    kind: 'watering',
    name: 'Watering Can',
    rarity: 'Common',
    baseCost: 120,
    perk: 'Ribbed alloy tank, illuminated fluid sight-gauge & flared diffuser rose. Scales +50% to +242% growth and 42-stud AoE radius.',
    color: '#2f7cd6',
  },
  {
    kind: 'basket',
    name: 'Harvest Basket',
    rarity: 'Uncommon',
    baseCost: 150,
    perk: 'Flared hopper walls, forged arch handle & rune crest gem. Grants up to +120% Coins & 42-stud auto-reap aura.',
    color: '#198754',
  },
  {
    kind: 'pickaxe',
    name: 'Sky Pickaxe',
    rarity: 'Rare',
    baseCost: 180,
    perk: 'Pommel-capped haft, socketed crystal core & double-bevel pick spikes. Scales 15 DMG to 8,100+ DMG per swing.',
    color: '#d97706',
  },
  {
    kind: 'blade',
    name: 'Celestial Blade',
    rarity: 'Epic',
    baseCost: 220,
    perk: 'Swept dragon-wing crossguard, glowing fuller rune channel & spear point. Scales 24 DMG to 18,700+ Boss DMG.',
    color: '#c92a2a',
  },
] as const;

const TOOL_RANKS = [
  '1. Wood', '2. Copper', '3. Bronze', '4. Iron', '5. Steel',
  '6. Silver', '7. Gold', '8. Platinum', '9. Cobalt', '10. Sapphire',
  '11. Emerald', '12. Ruby', '13. Obsidian', '14. Mithril', '15. Starlight',
  '16. Solar', '17. Lunar', '18. Eclipse', '19. Crystal', '20. Dragonic',
  '21. Celestial', '22. Astral', '23. Void', '24. Aether', '25. Omega MAX',
];

const BOSSES = [
  {
    kind: 'golem',
    name: 'Elder Crystal Golem',
    rarity: 'Rare',
    hp: 1800,
    dmg: 18,
    coins: 1600,
    gems: 15,
    drops: '3 Star Crystal + 1 Azure Mithril + 1 Guardian Core',
    body: '#6280b2',
    core: '#76e4ff',
    scale: 'Colossal monolithic rock-plate shoulders, glowing chest fissure & spiked quartz gauntlets',
  },
  {
    kind: 'wyrm',
    name: 'Ignis Sky Wyrm',
    rarity: 'Legendary',
    hp: 8500,
    dmg: 26,
    coins: 6500,
    gems: 45,
    drops: '3 Azure Mithril + 2 Void Obsidian + 1 Guardian Core',
    body: '#c2342e',
    core: '#ffc640',
    scale: 'S-necked crimson dragon boss with 2-joint phalanx wings, swept twin horns & spade whip tail',
  },
  {
    kind: 'overlord',
    name: 'Void Aether Overlord',
    rarity: 'Mythic',
    hp: 35000,
    dmg: 35,
    coins: 22000,
    gems: 140,
    drops: '4 Void Obsidian + 3 Aetherium + 2 Guardian Cores',
    body: '#302052',
    core: '#d660ff',
    scale: 'Armored obsidian titan orbited by interlocking neon astrolabe rings & rune staff',
  },
] as const;

const HOUSE_TIERS = [
  { lv: 1, name: 'Sky Garden Gazebo', rarity: 'Common', cost: 0, size: '38x38', plots: 2, bonus: '+0%', look: 'Carved Marble Gazebo, Trophy Pedestal, Return Portal & Architect Console' },
  { lv: 2, name: 'Botanist Oak Cottage', rarity: 'Common', cost: 450, size: '42x42', plots: 2, bonus: '+8%', look: 'Oak conservatory paneling, stone Hearth Fireplace & Home Seed Terminal' },
  { lv: 3, name: 'Sunroom Glass Villa', rarity: 'Uncommon', cost: 1100, size: '44x44', plots: 2, bonus: '+16%', look: 'Tall leaded-glass greenhouse bays & Home Pro Gear Workbench' },
  { lv: 4, name: 'Conservatory Forge Manor', rarity: 'Rare', cost: 2400, size: '48x48', plots: 3, bonus: '+24%', look: '3rd Villa Plot, marble side wing & Personal Horn Blacksmith Anvil' },
  { lv: 5, name: 'Growtopia Sky Hall', rarity: 'Rare', cost: 4800, size: '50x50', plots: 3, bonus: '+32%', look: 'Carved White World Door Arch & Indoor Weather Machine Console' },
  { lv: 6, name: 'Emerald Pet Sanctuary', rarity: 'Epic', cost: 9000, size: '52x52', plots: 3, bonus: '+40%', look: 'Suspended Crystal Chandelier & Carved Pet Sanctuary Perch' },
  { lv: 7, name: 'Starlight Grand Estate', rarity: 'Epic', cost: 16500, size: '54x54', plots: 4, bonus: '+48%', look: '4th Villa Plot, columned Entry Portico & vaulted starlight roof truss' },
  { lv: 8, name: 'Dragonstone Keep', rarity: 'Legendary', cost: 30000, size: '56x56', plots: 4, bonus: '+56%', look: 'Gothic stone buttresses, Crimson Dragon Banners & Direct Citadel Boss Shrine' },
  { lv: 9, name: 'Aether Observatory Villa', rarity: 'Legendary', cost: 55000, size: '58x58', plots: 4, bonus: '+64%', look: 'Faceted Starlit Glass Observatory Dome & Courtyard Aether Fountain' },
  { lv: 10, name: 'Celestial Sky Palace', rarity: 'Mythic', cost: 100000, size: '60x60', plots: 5, bonus: '+75%', look: '5th Celestial Plot, rotating Golden Halo Ring & MAX +75% passive income' },
] as const;

const WEATHERS = [
  { name: 'Clear Morning Sky', cost: 'Free', boost: '1x', color: '#bee0f8', desc: 'Sunlit sky conservatory atmosphere & clear horizon fog.' },
  { name: 'Sunny Weather Machine', cost: '750c', boost: '2x', color: '#ffea9e', desc: 'Permanent golden solar rays & 2x global crop growth.' },
  { name: 'Rainy Weather Machine', cost: '1,200c', boost: 'Auto-Water', color: '#8ab7de', desc: 'Steady cerulean rain that auto-waters every planted bed.' },
  { name: 'Rainbow Weather Machine', cost: '2,400c', boost: '3x', color: '#d7a8e6', desc: 'Refractive prism twilight + rainbow rain + 3x growth.' },
  { name: 'Starlight Night Machine', cost: '3,500c', boost: 'Mutate+', color: '#384480', desc: 'Astral nightfall boosting Golden & Galaxy crop mutations.' },
  { name: 'Galaxy Nebula Machine', cost: '5,200c', boost: '3x', color: '#583e94', desc: 'Deep cosmic nebula rain + 3x accelerated harvest cycle.' },
  { name: 'Midas Sunset Machine', cost: '7,800c', boost: '2x+Gold', color: '#f6c080', desc: 'Gilded horizon glow + golden meteor showers.' },
  { name: 'Cosmic Storm Machine', cost: '14,000c', boost: '4x', color: '#7a4cb2', desc: 'Apex sky storm combining solar surge, starfall & 4x growth.' },
] as const;

const PUBLIC_WORLDS = [
  { id: 'STARFARM', name: 'Royal Starlight Gardens', plots: 3, color: '#e0b24c', look: 'Golden Obelisk Plaza with White World Door return arch & 3 bonus beds.' },
  { id: 'CRYSTAL', name: 'Sapphire Crystal Haven', plots: 2, color: '#62ceff', look: 'Sapphire spire observatory with twin crystal harvest plots.' },
  { id: 'DRAGONS', name: 'Elder Dragon Oasis', plots: 2, color: '#d85448', look: 'Dragonstone basalt monument island with 2 sanctuary harvest plots.' },
] as const;

const GAME_PASSES_AND_PACKS = [
  { kind: 'GamePass', name: 'Auto-Water Can', robux: '149 R$', rarity: 'Uncommon', perk: 'Automatically waters all planted plots continuously.' },
  { kind: 'GamePass', name: 'Mega Harvest Basket', robux: '249 R$', rarity: 'Rare', perk: '2x Harvest AoE radius + permanent +25% Crop Coins.' },
  { kind: 'GamePass', name: 'Magnet Harvest Aura', robux: '299 R$', rarity: 'Rare', perk: 'Draws dropped crop crates directly into your cart inventory.' },
  { kind: 'GamePass', name: 'VIP Golden Cart', robux: '349 R$', rarity: 'Epic', perk: 'Gilded Delivery Cart + 2x Market payout for the entire server.' },
  { kind: 'GamePass', name: '+1 Sky Plot Slot', robux: '399 R$', rarity: 'Epic', perk: 'Unlocks an extra sky greenhouse plot for the team.' },
  { kind: 'GamePass', name: 'VIP Celestial Crown', robux: '699 R$', rarity: 'Mythic', perk: '[VIP] badge, +50% All Coins/Mining/Boss DMG & 2x Daily Gifts.' },
  { kind: 'Product', name: 'Server 3x Rainbow Rain', robux: '49 R$', rarity: 'Epic', perk: 'Summons server-wide 3x Rainbow Rain storm for every player.' },
  { kind: 'Product', name: 'Emerald Gem Pouch', robux: '69 R$', rarity: 'Rare', perk: '+120 Sky Gems instantly for Forged Elixirs & Pet Candies.' },
  { kind: 'Product', name: 'Pro Sky Starter Pack', robux: '79 R$', rarity: 'Mythic', perk: '+2,500 Coins, +50 Gems & 5m 2x Payout + Luck Boost.' },
  { kind: 'Product', name: 'Royal Coin Chest', robux: '99 R$', rarity: 'Uncommon', perk: '+5,000 Coins credited immediately.' },
  { kind: 'Product', name: 'Server Starfall Storm', robux: '149 R$', rarity: 'Epic', perk: 'Triggers Golden & Galaxy Starfall mutation storm globally.' },
  { kind: 'Product', name: 'Server 2x Party Boost', robux: '199 R$', rarity: 'Legendary', perk: 'Doubles ALL Coins & Boss Loot server-wide for 15 minutes.' },
  { kind: 'Product', name: 'Royal Gem Vault', robux: '299 R$', rarity: 'Mythic', perk: '+550 Sky Gems Best-Value Bundle.' },
] as const;

const RarityLabel: React.FC<{ rarity: string }> = ({ rarity }) => (
  <span
    className="text-[10px] font-bold uppercase tracking-[0.07em]"
    style={{ color: RARITY_COLOR[rarity] ?? RARITY_COLOR.Common }}
  >
    {rarity}
  </span>
);

const CreatureEmblem: React.FC<{ bodyColor: string; wingColor: string; accentColor: string; species: string }> = ({
  bodyColor,
  wingColor,
  accentColor,
  species,
}) => (
  <svg viewBox="0 0 96 76" className="h-16 w-20 shrink-0 rounded-lg border border-[#e7d093]/25 bg-[#0e1a15] p-1">
    {/* Swept 2-joint phalanx / pinion wings */}
    {species === 'fairy' ? (
      <>
        <path d="M40 36 C22 14, 6 16, 12 34 C16 42, 30 42, 40 38 Z" fill={wingColor} fillOpacity="0.82" stroke={accentColor} strokeWidth="0.9" />
        <path d="M56 36 C74 14, 90 16, 84 34 C80 42, 66 42, 56 38 Z" fill={wingColor} fillOpacity="0.82" stroke={accentColor} strokeWidth="0.9" />
        <path d="M40 40 C26 42, 16 56, 26 60 C34 62, 38 50, 42 44 Z" fill={wingColor} fillOpacity="0.65" stroke={accentColor} strokeWidth="0.8" />
        <path d="M56 40 C70 42, 80 56, 70 60 C62 62, 58 50, 54 44 Z" fill={wingColor} fillOpacity="0.65" stroke={accentColor} strokeWidth="0.8" />
      </>
    ) : species === 'dragon' ? (
      <>
        {/* Articulated bat membrane with phalanx finger spars */}
        <path d="M38 35 L20 12 L4 18 L12 42 L24 38 L32 45 Z" fill={wingColor} stroke={accentColor} strokeWidth="1.1" strokeLinejoin="round" />
        <path d="M20 12 L18 39 M20 12 L10 38" stroke={bodyColor} strokeWidth="1.2" />
        <path d="M58 35 L76 12 L92 18 L84 42 L72 38 L64 45 Z" fill={wingColor} stroke={accentColor} strokeWidth="1.1" strokeLinejoin="round" />
        <path d="M76 12 L78 39 M76 12 L86 38" stroke={bodyColor} strokeWidth="1.2" />
        {/* Articulated S-tail with spade */}
        <path d="M48 56 Q34 64 24 60 L17 57 L22 65 Z" fill={bodyColor} stroke={accentColor} strokeWidth="0.9" />
      </>
    ) : (
      <>
        {/* Layered raptorial feather pinions */}
        <path d="M38 34 L10 14 L8 26 L18 35 L14 42 L34 42 Z" fill={wingColor} stroke={accentColor} strokeWidth="1" />
        <path d="M58 34 L86 14 L88 26 L78 35 L82 42 L62 42 Z" fill={wingColor} stroke={accentColor} strokeWidth="1" />
      </>
    )}
    {/* Barrel ribcage + armored pectoral keel */}
    <path d="M38 32 L58 32 L54 54 L48 58 L42 54 Z" fill={bodyColor} />
    <path d="M42 36 L54 36 L50 53 L48 56 L46 53 Z" fill={accentColor} fillOpacity="0.85" />
    {/* S-Neck + Angular Skull */}
    <path d="M43 32 L45 20 L51 20 L53 32 Z" fill={bodyColor} />
    <polygon points="41,14 55,14 57,23 48,27 39,23" fill={bodyColor} stroke={accentColor} strokeWidth="0.8" />
    {/* Swept twin horns or crown crest */}
    {species === 'dragon' || species === 'wolf' ? (
      <>
        <polygon points="42,15 33,5 39,17" fill={accentColor} />
        <polygon points="54,15 63,5 57,17" fill={accentColor} />
      </>
    ) : species === 'fairy' ? (
      <ellipse cx="48" cy="10" rx="8" ry="2.2" fill="none" stroke={accentColor} strokeWidth="1.4" />
    ) : (
      <>
        <polygon points="41,16 36,9 44,14" fill={accentColor} />
        <polygon points="55,16 60,9 52,14" fill={accentColor} />
      </>
    )}
    {/* Fanged / Beak Jaw + Piercing Eyes */}
    <polygon points="44,21 41,19 45,19" fill={accentColor} />
    <polygon points="52,21 55,19 51,19" fill={accentColor} />
    <polygon points="45,23 51,23 48,28" fill={species === 'dragon' ? bodyColor : '#e5a93b'} />
  </svg>
);

const CropBotanicalEmblem: React.FC<{ color: string; family: CropFamily }> = ({ color, family }) => (
  <svg viewBox="0 0 48 48" className="h-11 w-11 shrink-0 rounded-lg border border-[#18241d]/12 bg-[#13221a] p-1">
    <path d="M24 41 L24 23" stroke="#4da861" strokeWidth="2.4" strokeLinecap="round" />
    <path d="M24 34 Q15 30 12 24 Q19 25 24 31" fill="#3a8c4d" />
    <path d="M24 34 Q33 30 36 24 Q29 25 24 31" fill="#4eb566" />
    {family === 'starfruit' && (
      <polygon
        points="24,6 28.5,15.5 39,17 31,24.5 33,35 24,30 15,35 17,24.5 9,17 19.5,15.5"
        fill={color}
        stroke="#ffffff"
        strokeOpacity="0.45"
        strokeWidth="1"
      />
    )}
    {family === 'crystal' && (
      <>
        <polygon points="24,5 29,15 27,28 21,28 19,15" fill={color} stroke="#ffffff" strokeOpacity="0.6" strokeWidth="0.9" />
        <polygon points="15,12 20,20 19,29 14,29 12,19" fill={color} fillOpacity="0.8" />
        <polygon points="33,12 36,19 34,29 29,29 28,20" fill={color} fillOpacity="0.8" />
      </>
    )}
    {family === 'blossom' && (
      <>
        {[0, 60, 120, 180, 240, 300].map((deg) => (
          <ellipse
            key={deg}
            cx="24"
            cy="12"
            rx="4.2"
            ry="7.5"
            fill={color}
            fillOpacity="0.88"
            transform={`rotate(${deg} 24 19)`}
          />
        ))}
        <circle cx="24" cy="19" r="3.6" fill="#fff3b0" />
      </>
    )}
    {family === 'grape' && (
      <>
        <path d="M10 10 H38 M13 10 V39 M35 10 V39" stroke="#7d5333" strokeWidth="1.8" />
        {[
          [20, 16], [28, 16], [18, 22], [24, 22], [30, 22], [21, 28], [27, 28], [24, 33],
        ].map(([cx, cy], idx) => (
          <circle key={idx} cx={cx} cy={cy} r="3.3" fill={color} stroke="#ffffff" strokeOpacity="0.35" strokeWidth="0.6" />
        ))}
      </>
    )}
    {family === 'melon' && (
      <>
        <ellipse cx="24" cy="20" rx="10" ry="9" fill={color} />
        <ellipse cx="24" cy="20" rx="4.5" ry="9" fill="none" stroke="#18241d" strokeOpacity="0.28" strokeWidth="1.2" />
        <path d="M24 11 C24 7 29 7 31 10" fill="none" stroke="#73c476" strokeWidth="1.5" />
      </>
    )}
    {(family === 'berry' || family === 'botanical') && (
      <>
        <circle cx="19" cy="21" r="5" fill={color} />
        <circle cx="29" cy="21" r="5" fill={color} />
        <circle cx="24" cy="14.5" r="5.5" fill={color} stroke="#ffffff" strokeOpacity="0.4" strokeWidth="0.8" />
      </>
    )}
  </svg>
);

const OreCrystalEmblem: React.FC<{ color: string }> = ({ color }) => (
  <svg viewBox="0 0 56 56" className="h-12 w-12 shrink-0 rounded-lg border border-[#18241d]/12 bg-[#11191e] p-1">
    <path d="M8 46 L16 32 L40 32 L48 46 Z" fill="#2c353d" />
    <polygon points="28,6 34,17 32,37 24,37 22,17" fill={color} stroke="#ffffff" strokeOpacity="0.55" strokeWidth="0.9" />
    <polygon points="15,15 21,21 23,37 16,37 12,24" fill={color} fillOpacity="0.82" />
    <polygon points="41,15 44,24 40,37 33,37 35,21" fill={color} fillOpacity="0.82" />
    <polygon points="28,6 28,37 32,37 34,17" fill="#ffffff" fillOpacity="0.2" />
  </svg>
);

const ToolEmblem: React.FC<{ kind: string; color: string }> = ({ kind, color }) => (
  <svg viewBox="0 0 56 56" className="h-12 w-12 shrink-0 rounded-lg border border-[#18241d]/12 bg-[#121f18] p-1.5">
    {kind === 'watering' && (
      <>
        <rect x="17" y="22" width="18" height="19" rx="2" fill={color} stroke="#e7d093" strokeWidth="1.2" />
        <path d="M20 22 V15 H32 V22" fill="none" stroke="#e7d093" strokeWidth="2.4" />
        <path d="M35 32 L47 18 L49 23 L35 37 Z" fill="#e7d093" />
        <rect x="22" y="27" width="8" height="9" rx="1" fill="#7be0ff" />
      </>
    )}
    {kind === 'basket' && (
      <>
        <path d="M16 25 C16 10, 40 10, 40 25" fill="none" stroke="#e7d093" strokeWidth="2.8" />
        <polygon points="10,25 46,25 40,44 16,44" fill={color} stroke="#e7d093" strokeWidth="1.3" />
        <line x1="14" y1="34" x2="42" y2="34" stroke="#e7d093" strokeOpacity="0.65" strokeWidth="1.2" />
        <circle cx="28" cy="34" r="3.5" fill="#9ef0b8" />
      </>
    )}
    {kind === 'pickaxe' && (
      <>
        <line x1="12" y1="45" x2="39" y2="18" stroke="#9e6d43" strokeWidth="3.5" strokeLinecap="round" />
        <path d="M18 13 Q34 11 45 28 L39 30 Q31 19 20 19 Z" fill={color} stroke="#ffe08a" strokeWidth="1" />
        <polygon points="35,15 41,21 37,25 31,19" fill="#7be0ff" />
      </>
    )}
    {kind === 'blade' && (
      <>
        <line x1="12" y1="44" x2="20" y2="36" stroke="#5e3a28" strokeWidth="4" strokeLinecap="round" />
        <path d="M14 30 L26 42 L23 43 L13 33 Z" fill="#e7d093" />
        <polygon points="22,34 45,11 47,9 44,14 25,37" fill={color} stroke="#ffffff" strokeOpacity="0.6" strokeWidth="1" />
        <line x1="25" y1="34" x2="42" y2="17" stroke="#9cf5ff" strokeWidth="1.4" />
      </>
    )}
  </svg>
);

const BossCrestEmblem: React.FC<{ kind: string; body: string; core: string }> = ({ kind, body, core }) => (
  <svg viewBox="0 0 88 72" className="h-16 w-20 shrink-0 rounded-lg border border-[#e7d093]/25 bg-[#0b1310] p-1">
    {kind === 'golem' && (
      <>
        <polygon points="16,28 28,18 60,18 72,28 66,46 54,58 34,58 22,46" fill={body} stroke={core} strokeWidth="1" />
        <polygon points="36,10 52,10 56,22 32,22" fill={body} />
        <polygon points="44,27 52,37 44,49 36,37" fill={core} />
        <rect x="38" y="14" width="12" height="3" fill={core} />
      </>
    )}
    {kind === 'wyrm' && (
      <>
        <path d="M36 32 L14 8 L4 18 L12 42 L30 39 Z" fill={body} stroke={core} strokeWidth="1" />
        <path d="M52 32 L74 8 L84 18 L76 42 L58 39 Z" fill={body} stroke={core} strokeWidth="1" />
        <path d="M38 24 L50 24 L54 58 L44 65 L34 58 Z" fill={body} />
        <polygon points="39,12 49,12 52,24 44,29 36,24" fill={body} stroke={core} strokeWidth="1" />
        <polygon points="39,12 30,4 37,15" fill={core} />
        <polygon points="49,12 58,4 51,15" fill={core} />
      </>
    )}
    {kind === 'overlord' && (
      <>
        <ellipse cx="44" cy="36" rx="34" ry="12" fill="none" stroke={core} strokeWidth="1.4" transform="rotate(-18 44 36)" />
        <ellipse cx="44" cy="36" rx="34" ry="12" fill="none" stroke={core} strokeOpacity="0.6" strokeWidth="1.2" transform="rotate(18 44 36)" />
        <polygon points="34,14 54,14 58,52 44,62 30,52" fill={body} stroke={core} strokeWidth="1" />
        <polygon points="44,24 51,36 44,48 37,36" fill={core} />
      </>
    )}
  </svg>
);

const HouseElevationEmblem: React.FC<{ lv: number }> = ({ lv }) => (
  <svg viewBox="0 0 64 52" className="h-12 w-14 shrink-0 rounded-lg border border-[#18241d]/12 bg-[#112119] p-1">
    {/* Floating stone platform */}
    <polygon points="8,42 56,42 48,48 16,48" fill="#6b7a72" />
    {/* Tiered structure */}
    <rect x={lv >= 7 ? 14 : 18} y={lv >= 7 ? 24 : 27} width={lv >= 7 ? 36 : 28} height={lv >= 7 ? 18 : 15} fill={lv >= 8 ? '#4c5261' : '#e6dfd0'} />
    {lv >= 3 && <rect x="25" y="29" width="14" height="10" fill="#8be0ff" fillOpacity="0.7" />}
    {lv >= 9 ? (
      <path d="M18 24 C18 9, 46 9, 46 24 Z" fill="#9de5ff" fillOpacity="0.75" stroke="#e7d093" strokeWidth="1.2" />
    ) : (
      <polygon points="11,27 32,12 53,27" fill={lv >= 8 ? '#a83430' : '#4a6b54'} />
    )}
    {lv === 10 && <ellipse cx="32" cy="8" rx="16" ry="3.2" fill="none" stroke="#ffd85e" strokeWidth="1.8" />}
  </svg>
);

export const RobloxCatalogView: React.FC = () => {
  const [cat, setCat] = useState<CategoryKey>('all');

  const tabs: { key: CategoryKey; label: string }[] = [
    { key: 'all', label: 'All (70+)' },
    { key: 'pets', label: 'Pets (8)' },
    { key: 'crops', label: 'Crops (20)' },
    { key: 'ores', label: 'Ores & Forge (13)' },
    { key: 'tools', label: 'Tools (25 Ranks)' },
    { key: 'bosses', label: 'Bosses (3)' },
    { key: 'houses', label: 'Sky Houses (10)' },
    { key: 'weather', label: 'Weather & Worlds' },
    { key: 'shop', label: 'Passes & Packs (13)' },
  ];

  const show = (k: CategoryKey) => cat === 'all' || cat === k;

  return (
    <div className="flex min-h-0 flex-1 flex-col gap-6 overflow-y-auto p-6">
      {/* Category Navigation */}
      <div className="flex flex-wrap gap-1.5 border-b border-[#18241d]/10 pb-3">
        {tabs.map((t) => (
          <button
            key={t.key}
            type="button"
            onClick={() => setCat(t.key)}
            className={`cursor-pointer whitespace-nowrap shrink-0 rounded-lg px-2.5 py-1.5 text-xs font-semibold transition-colors ${
              cat === t.key
                ? 'bg-[#1d6342] text-white'
                : 'bg-[#efe9da] text-[#18241d] hover:bg-[#e5decb]'
            }`}
          >
            {t.label}
          </button>
        ))}
      </div>

      {/* Studio 3D Concept Showcase Grid */}
      {cat === 'all' && (
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
          {[
            { src: proDragonStudy, title: 'Western Dragon Anatomy Study (Drakes & Wyrms)' },
            { src: proCompanionLineup, title: 'Sky Companion Lineup (Wolf, Owl, Griffin, Phoenix)' },
            { src: proBossTrio, title: 'Citadel Raid Bosses (Golem, Ignis Wyrm, Overlord)' },
            { src: proBotanicalCrops, title: 'Sculpted Botanical Crops & Trellises' },
            { src: proOresTools, title: 'Crystal Ore Clusters & Rank-25 Gear' },
            { src: proSkyPalace, title: 'Celestial Sky Palace & Sanctuary Tier 10' },
          ].map((p) => (
            <div key={p.title} className="overflow-hidden rounded-xl border border-[#18241d]/12 bg-white shadow-sm">
              <img src={p.src} alt={p.title} referrerPolicy="no-referrer" className="aspect-video w-full object-cover" />
              <div className="px-3 py-2 text-[11px] font-bold text-[#18241d]">{p.title}</div>
            </div>
          ))}
        </div>
      )}

      {/* 1. PETS */}
      {show('pets') && (
        <section className="space-y-3">
          <div className="flex flex-wrap items-baseline justify-between gap-2">
            <h3 className="text-sm font-bold text-[#18241d]">
              Anatomical Flying Dragons &amp; Sky Companions (Lv.1–Lv.50 in PetManager)
            </h3>
            <span className="text-[11px] text-[#53635a]">
              Two-joint phalanx wings, S-curved necks, pectoral keels &amp; 5-segment spade tails
            </span>
          </div>
          {cat === 'pets' && (
            <div className="grid grid-cols-2 gap-3">
              <img src={proDragonStudy} alt="Dragon Study Sheet" referrerPolicy="no-referrer" className="aspect-video w-full rounded-xl border border-[#18241d]/12 object-cover" />
              <img src={proCompanionLineup} alt="Companion Lineup Sheet" referrerPolicy="no-referrer" className="aspect-video w-full rounded-xl border border-[#18241d]/12 object-cover" />
            </div>
          )}
          <div className="grid gap-2.5 sm:grid-cols-2">
            {PETS.map((pet) => (
              <div key={pet.key} className="flex items-start gap-3 rounded-xl border border-[#18241d]/12 bg-white p-3 shadow-sm">
                <CreatureEmblem bodyColor={pet.bodyColor} wingColor={pet.wingColor} accentColor={pet.accentColor} species={pet.species} />
                <div className="min-w-0 flex-1">
                  <div className="flex items-baseline justify-between gap-2">
                    <span className="text-sm font-bold text-[#18241d]">{pet.name}</span>
                    <RarityLabel rarity={pet.rarity} />
                  </div>
                  <div className="mt-1 font-mono text-[11px] font-semibold tabular-nums text-[#1d6342]">
                    {pet.coinBonus} Coins · {pet.bossDps} Boss DPS · {pet.wings}s Wings · {pet.cost.toLocaleString()}c
                  </div>
                  <p className="mt-1 text-[11px] leading-relaxed text-[#53635a]">{pet.look}</p>
                </div>
              </div>
            ))}
          </div>
        </section>
      )}

      {/* 2. CROPS */}
      {show('crops') && (
        <section className="space-y-3">
          <div className="flex flex-wrap items-baseline justify-between gap-2">
            <h3 className="text-sm font-bold text-[#18241d]">
              All 20 Botanical 3D Sky Crops (7 Structural Models · Golden 3x &amp; Galaxy 5x)
            </h3>
            <span className="text-[11px] text-[#53635a]">
              Trellis Pergolas · Multi-Tier Blossoms · Crystal Spires · Ribbed Melons
            </span>
          </div>
          {cat === 'crops' && (
            <img src={proBotanicalCrops} alt="Botanical Sky Crops Concept" referrerPolicy="no-referrer" className="aspect-video max-h-60 w-full rounded-xl border border-[#18241d]/12 object-cover" />
          )}
          <div className="grid gap-2 sm:grid-cols-2 lg:grid-cols-4">
            {CROPS.map((crop) => (
              <div key={crop.name} className="flex items-center gap-2.5 rounded-xl border border-[#18241d]/12 bg-white p-2.5 shadow-sm">
                <CropBotanicalEmblem color={crop.color} family={crop.family} />
                <div className="min-w-0 flex-1">
                  <div className="flex items-baseline justify-between gap-1">
                    <span className="truncate text-xs font-bold text-[#18241d]">{crop.name}</span>
                    <RarityLabel rarity={crop.rarity} />
                  </div>
                  <div className="mt-0.5 text-[11px] tabular-nums text-[#53635a]">
                    {crop.seedCost}c · {crop.growTime}s → <strong className="text-[#1d6342]">{crop.sellValue.toLocaleString()}c</strong>
                  </div>
                </div>
              </div>
            ))}
          </div>
        </section>
      )}

      {/* 3. ORES & FORGE */}
      {show('ores') && (
        <section className="space-y-4">
          {cat === 'ores' && (
            <img src={proOresTools} alt="Ores and Tools Studio Sheet" referrerPolicy="no-referrer" className="aspect-video max-h-60 w-full rounded-xl border border-[#18241d]/12 object-cover" />
          )}
          <div>
            <h3 className="mb-2.5 text-sm font-bold text-[#18241d]">
              All 7 Faceted Quarry Crystal Clusters &amp; Citadel Trophy Drops
            </h3>
            <div className="grid gap-2 sm:grid-cols-2">
              {ORES.map((ore) => (
                <div key={ore.name} className="flex items-center gap-3 rounded-xl border border-[#18241d]/12 bg-white p-2.5 shadow-sm">
                  <OreCrystalEmblem color={ore.color} />
                  <div className="min-w-0 flex-1">
                    <div className="flex items-baseline justify-between gap-2">
                      <span className="text-xs font-bold text-[#18241d]">{ore.name}</span>
                      <RarityLabel rarity={ore.rarity} />
                    </div>
                    <div className="mt-0.5 font-mono text-[11px] font-semibold tabular-nums text-[#1d6342]">
                      {ore.hp > 0 ? `${ore.hp.toLocaleString()} HP · Pick Lv.${ore.minTier}+` : 'Boss Drop Exclusive'} · {ore.value.toLocaleString()}c · {ore.respawn}
                    </div>
                    <div className="text-[10px] text-[#53635a]">{ore.mat}</div>
                  </div>
                </div>
              ))}
            </div>
          </div>

          <div>
            <h3 className="mb-2.5 text-sm font-bold text-[#18241d]">All 6 Blacksmith Horn-Anvil Forge Relics &amp; Elixirs</h3>
            <div className="grid gap-2 sm:grid-cols-2">
              {FORGE_RECIPES.map((rec) => (
                <div key={rec.name} className="rounded-xl border border-[#18241d]/12 bg-white p-3 shadow-sm">
                  <div className="flex items-baseline justify-between gap-2">
                    <span className="text-xs font-bold text-[#18241d]">{rec.name}</span>
                    <RarityLabel rarity={rec.rarity} />
                  </div>
                  <div className="mt-1 font-mono text-[11px] font-semibold tabular-nums text-[#9c620a]">
                    {rec.cost.toLocaleString()}c · {rec.req}
                  </div>
                  <p className="mt-0.5 text-[11px] text-[#53635a]">{rec.effect}</p>
                </div>
              ))}
            </div>
          </div>
        </section>
      )}

      {/* 4. TOOLS */}
      {show('tools') && (
        <section className="space-y-3">
          {cat === 'tools' && (
            <img src={proOresTools} alt="Forged Rank Tools Sheet" referrerPolicy="no-referrer" className="aspect-video max-h-60 w-full rounded-xl border border-[#18241d]/12 object-cover" />
          )}
          <h3 className="text-sm font-bold text-[#18241d]">
            All 4 Sculpted 3D Backpack Tools × 25 Progression Ranks (ToolManager)
          </h3>
          <div className="grid gap-2.5 sm:grid-cols-2">
            {TOOL_LINES.map((tool) => (
              <div key={tool.name} className="flex items-start gap-3 rounded-xl border border-[#18241d]/12 bg-white p-3 shadow-sm">
                <ToolEmblem kind={tool.kind} color={tool.color} />
                <div className="min-w-0 flex-1">
                  <div className="flex items-baseline justify-between gap-2">
                    <span className="text-xs font-bold text-[#18241d]">{tool.name}</span>
                    <RarityLabel rarity={tool.rarity} />
                  </div>
                  <div className="mt-0.5 font-mono text-[11px] tabular-nums text-[#1d6342]">
                    Starts at {tool.baseCost}c · 25 Material Tiers
                  </div>
                  <p className="mt-1 text-[11px] text-[#53635a]">{tool.perk}</p>
                </div>
              </div>
            ))}
          </div>
          <div className="rounded-xl border border-[#18241d]/10 bg-[#f4f1e8] p-3">
            <div className="mb-1.5 text-[10px] font-bold uppercase tracking-wider text-[#53635a]">
              25 Material &amp; Aura Tiers (Wood → Mithril → Dragonic → Omega MAX)
            </div>
            <div className="grid grid-cols-3 gap-x-3 gap-y-1 text-[11px] font-semibold tabular-nums text-[#18241d] sm:grid-cols-5">
              {TOOL_RANKS.map((rank) => (
                <span key={rank} className="truncate">{rank}</span>
              ))}
            </div>
          </div>
        </section>
      )}

      {/* 5. RAID BOSSES */}
      {show('bosses') && (
        <section className="space-y-3">
          {cat === 'bosses' && (
            <img src={proBossTrio} alt="Citadel Raid Boss Trio" referrerPolicy="no-referrer" className="aspect-video max-h-60 w-full rounded-xl border border-[#18241d]/12 object-cover" />
          )}
          <h3 className="text-sm font-bold text-[#18241d]">
            All 3 East Citadel Raid Bosses (Sculpted Multi-Limb Rigs)
          </h3>
          <div className="grid gap-2.5 sm:grid-cols-3">
            {BOSSES.map((boss) => (
              <div key={boss.name} className="flex flex-col gap-2.5 rounded-xl border border-[#18241d]/12 bg-[#14231b] p-3.5 text-[#faf8f3] shadow-sm">
                <div className="flex items-start gap-2.5">
                  <BossCrestEmblem kind={boss.kind} body={boss.body} core={boss.core} />
                  <div className="min-w-0 flex-1">
                    <div className="text-sm font-bold text-[#e7d093]">{boss.name}</div>
                    <RarityLabel rarity={boss.rarity} />
                  </div>
                </div>
                <p className="text-[11px] leading-snug text-[#c7d6cc]">{boss.scale}</p>
                <div className="font-mono text-xs font-bold tabular-nums text-[#9ee8ba]">
                  {boss.hp.toLocaleString()} HP · Slam {boss.dmg} DMG
                </div>
                <div className="border-t border-white/10 pt-2 text-[11px] text-white">
                  +{boss.coins.toLocaleString()}c · +{boss.gems} Gems · {boss.drops}
                </div>
              </div>
            ))}
          </div>
        </section>
      )}

      {/* 6. SKY HOUSES */}
      {show('houses') && (
        <section className="space-y-3">
          {cat === 'houses' && (
            <img src={proSkyPalace} alt="Celestial Sky Palace Tier 10" referrerPolicy="no-referrer" className="aspect-video max-h-60 w-full rounded-xl border border-[#18241d]/12 object-cover" />
          )}
          <h3 className="text-sm font-bold text-[#18241d]">
            All 10 Upgradable Personal Sky Villa Estates (Lv.1–Lv.10)
          </h3>
          <div className="grid gap-2 sm:grid-cols-2">
            {HOUSE_TIERS.map((h) => (
              <div key={h.lv} className="flex items-center gap-3 rounded-xl border border-[#18241d]/12 bg-white p-2.5 shadow-sm">
                <HouseElevationEmblem lv={h.lv} />
                <div className="min-w-0 flex-1">
                  <div className="flex items-baseline justify-between gap-2">
                    <span className="text-xs font-bold text-[#18241d]">
                      Lv.{h.lv} · {h.name}
                    </span>
                    <RarityLabel rarity={h.rarity} />
                  </div>
                  <div className="mt-0.5 font-mono text-[11px] font-semibold tabular-nums text-[#1d6342]">
                    {h.cost === 0 ? 'Starter' : `${h.cost.toLocaleString()}c`} · {h.size} · {h.plots} Plots · {h.bonus} Coins
                  </div>
                  <p className="mt-0.5 text-[11px] text-[#53635a]">{h.look}</p>
                </div>
              </div>
            ))}
          </div>
        </section>
      )}

      {/* 7. WEATHER & PUBLIC WORLDS */}
      {show('weather') && (
        <section className="space-y-4">
          <div>
            <h3 className="mb-2.5 text-sm font-bold text-[#18241d]">
              All 8 Permanent Sky Weather Machines (+9 Timed Weather Tickets)
            </h3>
            <div className="grid gap-2 sm:grid-cols-2">
              {WEATHERS.map((w) => (
                <div key={w.name} className="flex items-center gap-2.5 rounded-xl border border-[#18241d]/12 bg-white p-2.5 shadow-sm">
                  <svg viewBox="0 0 36 36" className="h-10 w-10 shrink-0 rounded-lg border border-black/15">
                    <rect width="36" height="36" rx="6" fill={w.color} />
                    <circle cx="18" cy="14" r="6" fill="#ffffff" fillOpacity="0.65" />
                    <path d="M8 26 L18 20 L28 26 L28 36 L8 36 Z" fill="#162820" fillOpacity="0.28" />
                  </svg>
                  <div className="min-w-0 flex-1">
                    <div className="text-xs font-bold text-[#18241d]">{w.name}</div>
                    <div className="font-mono text-[11px] font-semibold tabular-nums text-[#1d6342]">
                      {w.cost} · Boost {w.boost}
                    </div>
                    <div className="text-[10px] text-[#53635a]">{w.desc}</div>
                  </div>
                </div>
              ))}
            </div>
          </div>
          <div>
            <h3 className="mb-2.5 text-sm font-bold text-[#18241d]">
              Featured White World Door Islands + 8 Expandable Sky Lands
            </h3>
            <div className="grid gap-2 sm:grid-cols-3">
              {PUBLIC_WORLDS.map((w) => (
                <div key={w.id} className="rounded-xl border border-[#18241d]/12 bg-white p-2.5 shadow-sm">
                  <div className="flex items-center gap-2">
                    <span className="h-3 w-3 shrink-0 rotate-45 border border-black/25" style={{ backgroundColor: w.color }} />
                    <span className="text-xs font-bold text-[#18241d]">{w.id} · {w.name}</span>
                  </div>
                  <div className="mt-1 text-[10px] text-[#53635a]">+{w.plots} Bonus Plots · {w.look}</div>
                </div>
              ))}
            </div>
          </div>
        </section>
      )}

      {/* 8. GAMEPASSES & ROBUX PACKS */}
      {show('shop') && (
        <section>
          <h3 className="mb-2.5 text-sm font-bold text-[#18241d]">
            All 13 Monetized GamePasses &amp; Developer Products
          </h3>
          <div className="grid gap-2 sm:grid-cols-2">
            {GAME_PASSES_AND_PACKS.map((item) => (
              <div key={item.name} className="flex items-center justify-between gap-2 rounded-xl border border-[#18241d]/12 bg-white p-2.5 shadow-sm">
                <div className="min-w-0">
                  <div className="flex items-baseline gap-2">
                    <span className="text-xs font-bold text-[#18241d]">{item.name}</span>
                    <RarityLabel rarity={item.rarity} />
                  </div>
                  <div className="mt-0.5 text-[10px] text-[#53635a]">{item.kind} · {item.perk}</div>
                </div>
                <span className="shrink-0 rounded-lg bg-[#162820] px-2.5 py-1 font-mono text-xs font-bold tabular-nums text-[#e7d093]">
                  {item.robux}
                </span>
              </div>
            ))}
          </div>
        </section>
      )}
    </div>
  );
};
