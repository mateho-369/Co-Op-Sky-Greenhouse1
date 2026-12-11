import elderCrystalGolemImg from '../assets/images/elder_crystal_golem_1796799794519.jpg';
import ignisSkyWyrmImg from '../assets/images/ignis_sky_wyrm_1796799981678.jpg';
import harvestBasketImg from '../assets/images/harvest_basket_1796799981195.jpg';
import skyFairyImg from '../assets/images/sky_fairy_1796799984682.jpg';
import crystalSkyWolfImg from '../assets/images/crystal_sky_wolf_1796799982566.jpg';
import emeraldStarOwlImg from '../assets/images/emerald_star_owl_1796799983140.jpg';
import goldenGriffinImg from '../assets/images/golden_griffin_1796799985145.jpg';

import regenWateringCanImg from '../assets/images/regen_watering_can_1796800579030.jpg';
import regenCrystalPickaxeImg from '../assets/images/regen_crystal_pickaxe_1796800579134.jpg';
import regenCelestialBladeImg from '../assets/images/regen_celestial_blade_1796800579828.jpg';
import regenSolarPhoenixImg from '../assets/images/regen_solar_phoenix_1796800580783.jpg';
import regenCrimsonDragonImg from '../assets/images/regen_crimson_dragon_1796802362200.jpg';
import regenAetherVoidWyrmImg from '../assets/images/regen_aether_void_wyrm_1796802362693.jpg';
import regenVoidOverlordImg from '../assets/images/regen_void_overlord_1796800582795.jpg';
import regenSkyConservatoryImg from '../assets/images/regen_sky_conservatory_1796800582500.jpg';

import proDragonStudyImg from '../assets/images/pro_dragon_study_1796645300622.jpg';
import proCompanionLineupImg from '../assets/images/pro_companion_lineup_1796645301369.jpg';
import proBossTrioImg from '../assets/images/pro_boss_citadel_trio_1796645302177.jpg';
import proBotanicalCropsImg from '../assets/images/pro_botanical_crops_1796645303228.jpg';
import proOresToolsImg from '../assets/images/pro_ores_and_tools_1796645302992.jpg';
import proSkyPalaceImg from '../assets/images/pro_sky_palace_tiers_1796645301892.jpg';
import skyGameIconImg from '../assets/images/sky_game_icon_1796633780811.jpg';
import skyWorldThumbnailImg from '../assets/images/sky_world_thumbnail_1796633780631.jpg';

export type AssetCategory = 'tool' | 'pet' | 'boss' | 'fruit' | 'house';

export interface DesignArenaAssetItem {
  id: string;
  step: number;
  category: AssetCategory;
  title: string;
  khmerLabel: string;
  robloxCustomName: string;
  assetIdSlot: string;
  defaultDone: boolean;
  sourceLabel: string;
  workspacePath: string;
  specs: string;
  image: string;
  imageDownloadName: string;
  resultImage?: string;
  glbUrl?: string;
  prompt: string;
}

export interface GallerySheetItem {
  id: string;
  kind: string;
  title: string;
  caption: string;
  image: string;
}

export const DESIGN_ARENA_ITEMS: DesignArenaAssetItem[] = [
  // ═══════════════════════════════════════════════════════════════════════════
  // 1. TOOLS & FORGE RELICS (All Old OBJ Removed -> Regenerate Better in DesignArena)
  // ═══════════════════════════════════════════════════════════════════════════
  {
    id: 'tool_watering_can',
    step: 1,
    category: 'tool',
    title: 'Golden Watering Can',
    khmerLabel: 'Tool ទី ១ · ធុងស្រោចទឹកមរកត-មាស',
    robloxCustomName: 'Tool_WateringCan',
    assetIdSlot: 'AssetIds.Tools.WateringCan',
    defaultDone: false,
    sourceLabel: 'បង្កើតថ្មី (លុបចាស់រួច) · រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/tools/Tool_WateringCan.glb',
    specs: 'Handheld Tool · Upright +Y · 2.5k–4.5k tris · PBR Brass & Emerald',
    image: regenWateringCanImg,
    imageDownloadName: '01_golden_watering_can.jpg',
    prompt: `Create a stylized 3D game-ready handheld Tool matching the reference image: "Golden Watering Can".
- Style: Stylized PBR low-poly Roblox cozy fantasy RPG aesthetic (~2,500–4,500 triangles), crisp beveled facets and brushed antique gold trim.
- Structure & Parts: Emerald-green enameled octagonal pitcher body adorned with raised golden botanical leaf relief, long curved brushed-brass pouring spout ending in a detailed rose sprinkler head, ornate curved brass strap handle, and golden base ring.
- Technical Requirements for Roblox GLB: Upright orientation (+Y up), flat bottom resting at Y = 0, centered at X = 0 and Z = 0, clean watertight geometry for attaching to a Roblox Tool Handle Grip. Export cleanly as binary .glb.`,
  },
  {
    id: 'tool_harvest_basket',
    step: 2,
    category: 'tool',
    title: 'Pro Harvest Basket',
    khmerLabel: 'Tool ទី ២ · កន្ត្រកប្រមូលផល',
    robloxCustomName: 'Tool_HarvestBasket',
    assetIdSlot: 'AssetIds.Tools.HarvestBasket',
    defaultDone: false,
    sourceLabel: 'បង្កើតថ្មី · រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/tools/Tool_HarvestBasket.glb',
    specs: 'Handheld Prop · Upright +Y · 2.5k–4k tris · PBR Wicker & Brass',
    image: harvestBasketImg,
    imageDownloadName: '02_pro_harvest_basket.jpg',
    prompt: `Create a stylized 3D game-ready prop matching the reference image: "Pro Harvest Basket".
- Style: Stylized PBR low-poly Roblox cozy fantasy aesthetic (~2,500–4,000 triangles), warm golden woven wicker with antique brass corner reinforcement.
- Structure & Parts: Deep woven wicker basket body braced with four brass corner plates, braided wooden arch handle accented with vine leaves, holding two glowing purple-blue cosmic berries and one glowing golden starfruit inside.
- Technical Requirements for Roblox GLB: Centered at X = 0, Z = 0, bottom at Y = 0, upright arch handle along +Y, watertight closed solid mesh ready for Roblox Tool Grip attachment. Export cleanly as binary .glb.`,
  },
  {
    id: 'tool_crystal_pickaxe',
    step: 3,
    category: 'tool',
    title: 'Crystal Sky Pickaxe',
    khmerLabel: 'Tool ទី ៣ · ពូថៅជីករ៉ែគ្រីស្តាល់',
    robloxCustomName: 'Tool_SkyPickaxe',
    assetIdSlot: 'AssetIds.Tools.CrystalPickaxe',
    defaultDone: false,
    sourceLabel: 'បង្កើតថ្មី (លុបចាស់រួច) · រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/tools/Tool_SkyPickaxe.glb',
    specs: 'Handheld Mining Pickaxe · Handle Vertical +Y · 3k–5k tris · Cyan Glow',
    image: regenCrystalPickaxeImg,
    imageDownloadName: '03_crystal_sky_pickaxe.jpg',
    prompt: `Create a stylized 3D game-ready mining Pickaxe matching the reference image: "Crystal Sky Pickaxe".
- Style: Stylized PBR low-poly Roblox fantasy RPG weapon aesthetic (~3,000–5,000 triangles), carved dark ironwood woodgrain and glowing faceted cyan ice crystal.
- Structure & Parts: Upright dark ironwood handle wrapped cleanly in brown leather grip tape with a faceted brass pommel cap at Y = 0, ornate engraved steel cross-collar at the top holding twin sharp glowing icy-cyan crystal pick blades plus top crystal spike.
- Technical Requirements for Roblox GLB: Vertical shaft along Y axis, pommel base at Y = 0, centered X = 0, Z = 0, subtle emissive cyan glow on crystals, clean watertight mesh. Export cleanly as binary .glb.`,
  },
  {
    id: 'tool_celestial_blade',
    step: 4,
    category: 'tool',
    title: 'Celestial Sky Blade',
    khmerLabel: 'Tool ទី ៤ · ដាវសួគ៌ Celestial',
    robloxCustomName: 'Tool_CelestialBlade',
    assetIdSlot: 'AssetIds.Tools.CelestialBlade',
    defaultDone: true,
    sourceLabel: 'រួចរាល់ · ប្រមូល & កែសម្រួល Handle GLB (Studio-Ready)',
    workspacePath: 'assets_export/tools/Tool_CelestialBlade.glb',
    specs: 'Tip +Y · Pommel Y = 0 · 9,766 tris · 42 parts · Handle @ Grip',
    image: regenCelestialBladeImg,
    imageDownloadName: '04_celestial_sky_blade.jpg',
    resultImage: '/previews/results/Tool_CelestialBlade_Preview.png',
    glbUrl: '/previews/results/Tool_CelestialBlade.glb',
    prompt: `Create a stylized 3D game-ready RPG sword matching the reference image: "Celestial Sky Blade".
- Style: Stylized PBR low-poly Roblox fantasy weapon aesthetic (~3,000–5,500 triangles), polished silver-steel bevels, brushed gold winged guard, and glowing violet-cyan celestial runes.
- Structure & Parts: Crescent golden star pommel, deep navy leather-wrapped grip, winged golden crossguard housing a bright sapphire diamond gem at center, and a wide beveled silver blade with glowing cyan-violet sky runes etched along the fuller.
- Technical Requirements for Roblox GLB: Sword standing vertically tip pointing +Y, pommel bottom at Y = 0, centered X = 0, Z = 0, flat blade facing -Z/+Z, watertight clean solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'relic_growth_elixir',
    step: 5,
    category: 'tool',
    title: 'Botanical Growth Elixir',
    khmerLabel: 'Forge Relic · ថ្នាំបំប៉នដំណាំ',
    robloxCustomName: 'Relic_GrowthElixir',
    assetIdSlot: 'AssetIds.Relics.GrowthElixir',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/tools/Relic_GrowthElixir.glb',
    specs: 'Alchemy Flask Prop · Upright +Y · 1.5k–3k tris · Emissive Emerald',
    image: '/previews/isolated/relic_growth_elixir.jpg',
    imageDownloadName: '05_botanical_growth_elixir.jpg',
    prompt: `Create a stylized 3D game prop model matching the reference image: "Botanical Growth Elixir".
- Style: Stylized PBR low-poly Roblox fantasy alchemy prop (~1,500–3,000 triangles), round glass potion flask with bright glowing emerald-green swirling liquid inside and brass/cork stopper.
- Structure & Parts: Spherical clear bottle base filled with glowing bubbling green elixir, beveled bottle neck with brass collar, chunky warm brown cork plug, and golden botanical drop charm tag.
- Technical Requirements for Roblox GLB: Upright along +Y, rounded flat base at Y = 0, centered X = 0, Z = 0, clean watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'relic_dragonbane_charm',
    step: 6,
    category: 'tool',
    title: 'Dragonbane Star Charm',
    khmerLabel: 'Forge Relic · គ្រឿងលម្អផ្កាយ Dragonbane',
    robloxCustomName: 'Relic_DragonbaneCharm',
    assetIdSlot: 'AssetIds.Relics.DragonbaneCharm',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/tools/Relic_DragonbaneCharm.glb',
    specs: 'Relic Talisman Prop · Upright +Y · 1.5k–3k tris · Gold & Violet Ribbon',
    image: '/previews/isolated/relic_dragonbane_charm.jpg',
    imageDownloadName: '06_dragonbane_star_charm.jpg',
    prompt: `Create a stylized 3D game relic talisman matching the reference image: "Dragonbane Star Charm".
- Style: Stylized PBR low-poly Roblox fantasy RPG badge/amulet (~1,500–3,000 triangles), gleaming bevelled gold star medallion tied with royal blue-violet silk ribbons.
- Structure & Parts: Thick five-pointed beveled glowing golden star core set in a slim gold ring, topped with a layered silk ribbon bow and twin flowing ribbon tails.
- Technical Requirements for Roblox GLB: Front face toward -Z, centered X = 0 and Z = 0, bottom grounded cleanly at Y = 0, watertight closed meshes. Export cleanly as binary .glb.`,
  },
  {
    id: 'relic_celestial_crown',
    step: 7,
    category: 'tool',
    title: 'Celestial Pro Crown',
    khmerLabel: 'Mythic Relic · មកុដមហាសេដ្ឋី Celestial',
    robloxCustomName: 'Relic_CelestialCrown',
    assetIdSlot: 'AssetIds.Relics.CelestialCrown',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/tools/Relic_CelestialCrown.glb',
    specs: 'Head Accessory / Relic · Upright +Y · 2k–4k tris · Gold & Sapphire',
    image: '/previews/isolated/relic_celestial_crown.jpg',
    imageDownloadName: '07_celestial_pro_crown.jpg',
    prompt: `Create a stylized 3D game crown accessory matching the reference image: "Celestial Pro Crown".
- Style: Stylized PBR low-poly Roblox royal mythic crown (~2,000–4,000 triangles), polished heavy royal gold band set with faceted sapphire and violet-amethyst gems.
- Structure & Parts: Tall royal golden crown with central tall spire topped with an amethyst diamond finial, flanked by pointed golden prongs, and a bright glowing faceted diamond sapphire centerpiece gem around the rim.
- Technical Requirements for Roblox GLB: Upright +Y axis, flat bottom rim resting at Y = 0, centered X = 0 and Z = 0, front sapphire facing -Z, watertight mesh. Export cleanly as binary .glb.`,
  },

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. EAST CITADEL RAID BOSSES (3 Bosses — Regenerate All 3 Crisp in DesignArena)
  // ═══════════════════════════════════════════════════════════════════════════
  {
    id: 'boss_crystal_golem',
    step: 8,
    category: 'boss',
    title: 'Elder Crystal Golem',
    khmerLabel: 'Boss ទី ១ · យក្សថ្មគ្រីស្តាល់',
    robloxCustomName: 'Boss_crystal_golem',
    assetIdSlot: 'AssetIds.Bosses.crystal_golem',
    defaultDone: true,
    sourceLabel: 'រួចរាល់ · ពី DesignArena (Studio-Ready GLB 4× Scale)',
    workspacePath: 'assets_export/boss_golem/Boss_crystal_golem.glb',
    specs: 'Facing -Z · Ground Y = 0 · 5,030 tris · 35 parts · 9.8×13.8×6.3 studs',
    image: elderCrystalGolemImg,
    imageDownloadName: '08_elder_crystal_golem.jpg',
    resultImage: '/previews/results/Boss_crystal_golem_Preview.png',
    glbUrl: '/previews/results/Boss_crystal_golem.glb',
    prompt: `Create a stylized 3D game-ready Raid Boss model matching the reference image: "Elder Crystal Golem".
- Style: Stylized PBR low-poly Roblox fantasy RPG aesthetic (~4,000–7,000 triangles), crisp beveled dark basalt rock armor plates and glowing translucent cyan crystal spires.
- Structure & Parts: Massive broad-shouldered basalt torso with bright glowing cyan diamond chest core, twin cyan ice-crystal spires erupting from pauldrons, horned stone knight helm with glowing cyan visor slit, heavy stone arms and grounded legs, and giant glowing cyan crystal warhammer in right hand.
- Technical Requirements for Roblox GLB: Upright posture facing forward along -Z axis, feet grounded at Y = 0, centered X = 0 and Z = 0, watertight clean geometry. Export cleanly as binary .glb.`,
  },
  {
    id: 'boss_ignis_wyrm',
    step: 9,
    category: 'boss',
    title: 'Ignis Sky Wyrm',
    khmerLabel: 'Boss ទី ២ · នាគភ្លើង Ignis',
    robloxCustomName: 'Boss_ignis_wyrm',
    assetIdSlot: 'AssetIds.Bosses.ignis_wyrm',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/boss_ignis/Boss_ignis_wyrm.glb',
    specs: 'Facing -Z · Hovering Horizontal · 5k–8k tris · Emissive Ember',
    image: ignisSkyWyrmImg,
    imageDownloadName: '09_ignis_sky_wyrm.jpg',
    prompt: `Create a stylized 3D game-ready winged dragon Raid Boss matching the reference image: "Ignis Sky Wyrm".
- Style: Stylized PBR low-poly Roblox fantasy RPG aesthetic (~5,000–8,000 triangles), layered crimson basalt scales with glowing molten magma chest seams.
- Structure & Parts: Crimson armored dragon body with glowing lava chest plates, long S-curved neck with ember dorsal spines, dark obsidian-horned dragon skull, massive outstretched bat wings with glowing ember membranes, clawed legs, and spiked tail.
- Technical Requirements for Roblox GLB: Hovering horizontally (NOT nose-down), snout facing forward along -Z axis, symmetric wings along +/-X, centered X = 0 and Z = 0, double-sided translucent wing membranes. Export cleanly as binary .glb.`,
  },
  {
    id: 'boss_void_overlord',
    step: 10,
    category: 'boss',
    title: 'Void Aether Overlord',
    khmerLabel: 'Boss ទី ៣ · អធិរាជ Void Aether',
    robloxCustomName: 'Boss_void_overlord',
    assetIdSlot: 'AssetIds.Bosses.void_overlord',
    defaultDone: false,
    sourceLabel: 'បង្កើតថ្មី (លុបចាស់រួច) · រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/boss_overlord/Boss_void_overlord.glb',
    specs: 'Facing -Z · Upright +Y · 5k–8k tris · Staff + Back Halo Rings',
    image: regenVoidOverlordImg,
    imageDownloadName: '10_void_aether_overlord.jpg',
    prompt: `Create a stylized 3D game-ready Mythic Cosmic Sorcerer Raid Boss matching the reference image: "Void Aether Overlord".
- Style: Stylized PBR low-poly Roblox fantasy RPG boss aesthetic (~5,000–8,000 triangles), layered obsidian steel plates, glowing cyan-violet chest core gem, and glowing cosmic purple energy.
- Structure & Parts: Armored dark obsidian mage body with sharp layered shoulder pauldrons, bright glowing cyan-violet diamond chest crystal core, horned hooded helm with glowing magenta eyes, tattered dark violet cape, ornate astral vortex staff gripped in right hand, and concentric glowing golden-violet rune halo rings floating behind shoulders.
- Technical Requirements for Roblox GLB: Upright standing posture facing forward along -Z axis, boots grounded at Y = 0, centered X = 0 and Z = 0, watertight clean geometry. Export cleanly as binary .glb.`,
  },

  // ═══════════════════════════════════════════════════════════════════════════
  // 3. ALL 8 COMPANION PETS (6 Todo Including Regenerated Phoenix + 2 Real GLBs Done)
  // ═══════════════════════════════════════════════════════════════════════════
  {
    id: 'pet_fairy',
    step: 11,
    category: 'pet',
    title: 'Sky Fairy',
    khmerLabel: 'Pet ទី ១ · ទេពធីតាមេឃ',
    robloxCustomName: 'Pet_fairy',
    assetIdSlot: 'AssetIds.Pets.fairy',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/fairy/Pet_fairy.glb',
    specs: 'Facing -Z · Floating Sylph · 3k–5k tris · Pastel Lilac & Gold',
    image: skyFairyImg,
    imageDownloadName: '11_sky_fairy.jpg',
    prompt: `Create a stylized 3D companion pet model matching the reference image: "Sky Fairy".
- Style: Stylized PBR low-poly Roblox cute chibi fantasy aesthetic (~3,000–5,500 triangles), smooth clean shading, vibrant lavender-pink petal dress and warm gold leaf crown.
- Structure & Parts: Floating chibi fairy with tiny golden crown, layered blossom-petal skirt in soft lavender-pink, four translucent iridescent butterfly wings on back, and tiny warm glowing star wand held in one hand.
- Technical Requirements for Roblox GLB: Upright hovering posture facing forward along -Z axis, symmetric wings along +/-X, centered X = 0 and Z = 0, double-sided translucent wings. Export cleanly as binary .glb.`,
  },
  {
    id: 'pet_wolf',
    step: 12,
    category: 'pet',
    title: 'Crystal Sky Wolf',
    khmerLabel: 'Pet ទី ២ · ចចកគ្រីស្តាល់',
    robloxCustomName: 'Pet_wolf',
    assetIdSlot: 'AssetIds.Pets.wolf',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/wolf/Pet_wolf.glb',
    specs: 'Facing -Z · Quadruped · 3k–5.5k tris · Azure Fur & Cyan Crystal',
    image: crystalSkyWolfImg,
    imageDownloadName: '12_crystal_sky_wolf.jpg',
    prompt: `Create a stylized 3D companion pet model matching the reference image: "Crystal Sky Wolf".
- Style: Stylized PBR low-poly Roblox fantasy aesthetic (~3,000–5,500 triangles), smooth sculpted azure fur and faceted glowing ice-blue crystal shards.
- Structure & Parts: Noble sky-blue wolf standing on all four paws, glowing cyan ice-crystal spikes along neck mane and spine, small icy feathered wing tufts on shoulders, fluffy frosted tail, and glowing sky-blue eyes.
- Technical Requirements for Roblox GLB: Standing facing forward along -Z axis, paws grounded at Y = 0, centered X = 0 and Z = 0, watertight clean geometry. Export cleanly as binary .glb.`,
  },
  {
    id: 'pet_owl',
    step: 13,
    category: 'pet',
    title: 'Emerald Star Owl',
    khmerLabel: 'Pet ទី ៣ · ទីទុយផ្កាយមរកត',
    robloxCustomName: 'Pet_owl',
    assetIdSlot: 'AssetIds.Pets.owl',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/owl/Pet_owl.glb',
    specs: 'Facing -Z · Hovering Bird · 3k–5.5k tris · Emerald & Gold',
    image: emeraldStarOwlImg,
    imageDownloadName: '13_emerald_star_owl.jpg',
    prompt: `Create a stylized 3D companion pet model matching the reference image: "Emerald Star Owl".
- Style: Stylized PBR low-poly Roblox cozy fantasy aesthetic (~3,000–5,500 triangles), crisp sculpted feather tufts with clean emerald-green, cream, and gold colors.
- Structure & Parts: Plump mystical emerald owl with cream breast plumage, swept golden brow feather horns, large expressive warm amber eyes, small golden beak, widespread emerald wings tipped with glowing golden star accents, and small golden talons.
- Technical Requirements for Roblox GLB: Facing forward along -Z axis, symmetric outstretched wings along +/-X, upright chest facing -Z, centered X = 0 and Z = 0, watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'pet_drake',
    step: 14,
    category: 'pet',
    title: 'Night Drake',
    khmerLabel: 'Pet ទី ៤ · នាគរាត្រី',
    robloxCustomName: 'Pet_drake',
    assetIdSlot: 'AssetIds.Pets.drake',
    defaultDone: true,
    sourceLabel: 'រួចរាល់ · ពី DesignArena (Rotated -Z & 1.2× Studio-Ready)',
    workspacePath: 'assets_export/drake/Pet_drake.glb',
    specs: 'Facing -Z · Ground Y = 0 · 5,760 tris · 12 parts · 6 PBR Textures',
    image: '/previews/isolated/pet_night_drake.jpg',
    imageDownloadName: '14_night_drake.jpg',
    resultImage: '/previews/results/Pet_drake_Preview.png',
    glbUrl: '/previews/results/Pet_drake.glb',
    prompt: `Create a stylized 3D companion dragon model matching the reference image: "Night Drake".
- Style: Stylized PBR low-poly Roblox fantasy aesthetic (~3,500–6,000 triangles), sleek dark indigo-violet dragon scales with pale lavender ribbed belly plates and subtle lilac accents.
- Structure & Parts: Agile dragon torso on sturdy clawed legs, curved neck, swept horned head, broad outstretched dark violet leather bat wings, and arrow-spade tipped curved tail.
- Technical Requirements for Roblox GLB: Snout facing forward along -Z axis, horizontal upright dragon stance, symmetric wings along +/-X, centered X = 0 and Z = 0, double-sided wing membranes. Export cleanly as binary .glb.`,
  },
  {
    id: 'pet_griffin',
    step: 15,
    category: 'pet',
    title: 'Golden Griffin',
    khmerLabel: 'Pet ទី ៦ · ឥន្ទ្រីសិង្ហមាស',
    robloxCustomName: 'Pet_griffin',
    assetIdSlot: 'AssetIds.Pets.griffin',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/griffin/Pet_griffin.glb',
    specs: 'Facing -Z · Winged Guardian · 4k–6.5k tris · Royal Gold & Ivory',
    image: goldenGriffinImg,
    imageDownloadName: '15_golden_griffin.jpg',
    prompt: `Create a stylized 3D companion pet model matching the reference image: "Golden Griffin".
- Style: Stylized PBR low-poly Roblox royal fantasy aesthetic (~4,000–6,500 triangles), gleaming gilded gold chestplate armor, tawny-gold lion hindquarters, and layered cream-gold feathers.
- Structure & Parts: Eagle-lion hybrid with proud eagle head, crowned golden feather crest, hooked ivory beak, ornate gold chest armor, muscular lion body with tufted tail, clawed talons, and wide outstretched feathered wings.
- Technical Requirements for Roblox GLB: Facing forward along -Z axis, symmetric outstretched wings along +/-X, centered X = 0 and Z = 0, clean watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'pet_phoenix',
    step: 16,
    category: 'pet',
    title: 'Solar Phoenix',
    khmerLabel: 'Pet ទី ៧ · ហង្សភ្លើង Solar',
    robloxCustomName: 'Pet_phoenix',
    assetIdSlot: 'AssetIds.Pets.phoenix',
    defaultDone: false,
    sourceLabel: 'បង្កើតថ្មី (លុបចាស់រួច) · រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/phoenix/Pet_phoenix.glb',
    specs: 'Facing -Z · Flying Phoenix · 4k–6.5k tris · Crimson & Solar Flame',
    image: regenSolarPhoenixImg,
    imageDownloadName: '16_solar_phoenix.jpg',
    prompt: `Create a stylized 3D Legendary companion bird matching the reference image: "Solar Phoenix".
- Style: Stylized PBR low-poly Roblox fantasy RPG aesthetic (~4,000–6,500 triangles), sculpted crimson-and-gold layered feathers with glowing solar flame wingtips.
- Structure & Parts: Noble flying phoenix with ornate embossed golden sun breastplate armor, fiery five-plume golden crown crest, fierce hooked golden beak and warm amber eyes, wide outstretched crimson-gold layered wings tipped with translucent glowing fire feathers, and three long trailing flame-tipped ribbon tail plumes.
- Technical Requirements for Roblox GLB: Facing forward along -Z axis, symmetric wingspan along +/-X, centered X = 0 and Z = 0, clean watertight geometry. Export cleanly as binary .glb.`,
  },
  {
    id: 'pet_dragon',
    step: 17,
    category: 'pet',
    title: 'Crimson Sky Dragon',
    khmerLabel: 'Pet ទី ៥ · នាគក្រហមមេឃ (បង្កើតថ្មី)',
    robloxCustomName: 'Pet_dragon',
    assetIdSlot: 'AssetIds.Pets.dragon',
    defaultDone: false,
    sourceLabel: 'បង្កើតថ្មី (លុបចាស់រួច) · រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/dragon/Pet_dragon.glb',
    specs: 'Facing -Z · Flying Dragon · 4k–6.5k tris · Faceted Crimson & Gold Crown',
    image: regenCrimsonDragonImg,
    imageDownloadName: '17_crimson_sky_dragon.jpg',
    prompt: `Create a stylized 3D companion dragon model matching the reference image: "Crimson Sky Dragon".
- Style: Stylized PBR low-poly Roblox fantasy RPG aesthetic (~4,000–6,500 triangles), crisp faceted rose-crimson dragon scales, gleaming gold crown horns, and glowing soft pink-magenta translucent bat wing membranes.
- Structure & Parts: Agile crimson sky dragon hovering in flight with S-curved belly-plated neck, sharp sculpted horned head topped with a golden crown crest and glowing amber eyes, broad outstretched crimson bat wings with warm translucent inner membranes, clawed forelimbs and hindlegs, and arrow-spade tipped tail.
- Technical Requirements for Roblox GLB: Snout facing forward along -Z axis, horizontal upright hovering flight posture, symmetric outstretched wings along +/-X, centered X = 0 and Z = 0, double-sided translucent wing membranes. Export cleanly as binary .glb.`,
  },
  {
    id: 'pet_void_dragon',
    step: 18,
    category: 'pet',
    title: 'Aether Void Wyrm',
    khmerLabel: 'Pet ទី ៨ · នាគអវកាស Void (បង្កើតថ្មី)',
    robloxCustomName: 'Pet_void_dragon',
    assetIdSlot: 'AssetIds.Pets.void_dragon',
    defaultDone: false,
    sourceLabel: 'បង្កើតថ្មី (លុបចាស់រួច) · រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/void_dragon/Pet_void_dragon.glb',
    specs: 'Facing -Z · Cosmic Wyrm · 4k–6.5k tris · Obsidian & Glowing Cyan/Violet',
    image: regenAetherVoidWyrmImg,
    imageDownloadName: '18_aether_void_wyrm.jpg',
    prompt: `Create a stylized 3D Mythic companion dragon matching the reference image: "Aether Void Wyrm".
- Style: Stylized PBR low-poly Roblox cosmic fantasy RPG aesthetic (~4,000–6,500 triangles), dark iridescent obsidian-indigo dragon scales, glowing neon cyan horns and dorsal spikes, and translucent royal-violet bat wing membranes.
- Structure & Parts: Sleek obsidian-purple void dragon in hovering pose with glowing cyan curved horns, luminous cyan eyes, glowing neon-cyan dorsal crystal spine spikes running down neck and back, dark framed outstretched bat wings with glowing ultraviolet membranes, clawed limbs, and spade-tipped curving tail.
- Technical Requirements for Roblox GLB: Snout facing forward along -Z axis, horizontal hovering flight posture, symmetric wings along +/-X, centered X = 0 and Z = 0, double-sided translucent wing membranes. Export cleanly as binary .glb.`,
  },

  // ═══════════════════════════════════════════════════════════════════════════
  // 4. FRUITS, SKY CROPS & MINING ORES (13 Items -> Generate Clean 3D Props)
  // ═══════════════════════════════════════════════════════════════════════════
  {
    id: 'fruit_sunberry',
    step: 19,
    category: 'fruit',
    title: 'Golden Sunberry Fruit',
    khmerLabel: 'ផ្លែឈើ · Sunberry (Starter Crop)',
    robloxCustomName: 'Crop_Sunberry',
    assetIdSlot: 'AssetIds.Crops.Sunberry',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/fruits/Crop_Sunberry.glb',
    specs: 'Fruit Prop · Ground Y = 0 · 1k–2.5k tris · Sunny Gold & Green Leaves',
    image: '/previews/isolated/fruit_sunberry.jpg',
    imageDownloadName: '19_fruit_sunberry.jpg',
    prompt: `Create a stylized 3D stylized game fruit prop matching the reference image: "Golden Sunberry Fruit".
- Style: Stylized PBR low-poly Roblox cozy farming RPG aesthetic (~1,000–2,500 triangles), plump glossy warm amber-golden fruit with crisp emerald leaf crown.
- Structure & Parts: Plump luminous golden-orange berry fruit with soft warm gradient glow, curved wooden stem at top, and two fresh green faceted leaves sprouting neatly from the stem.
- Technical Requirements for Roblox GLB: Upright +Y axis, bottom rounded base resting at Y = 0, centered X = 0 and Z = 0, watertight clean geometry. Export cleanly as binary .glb.`,
  },
  {
    id: 'fruit_glowmelon',
    step: 20,
    category: 'fruit',
    title: 'Glowmelon Vine Planter',
    khmerLabel: 'ផ្លែឈើ · ឪឡឹកពន្លឺ Glowmelon',
    robloxCustomName: 'Crop_Glowmelon',
    assetIdSlot: 'AssetIds.Crops.Glowmelon',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/fruits/Crop_Glowmelon.glb',
    specs: 'Potted Crop · Ground Y = 0 · 2.5k–4.5k tris · Neon Lime Striped Melons',
    image: '/previews/isolated/fruit_glowmelon.jpg',
    imageDownloadName: '20_fruit_glowmelon.jpg',
    prompt: `Create a stylized 3D potted botanical crop model matching the reference image: "Glowmelon Vine Planter".
- Style: Stylized PBR low-poly Roblox fantasy greenhouse prop (~2,500–4,500 triangles), carved dark wood soil planter pot with twisted green climbing vine and glowing neon-lime striped melons.
- Structure & Parts: Carved round wood planter filled with dark soil, spiraled thick green botanical vine stem with wide serrated leaves, and three plump striped glowing lime-green melons hanging cleanly from stems.
- Technical Requirements for Roblox GLB: Upright +Y axis, pot base grounded flat at Y = 0, centered X = 0 and Z = 0, subtle emissive lime stripes on melons. Export cleanly as binary .glb.`,
  },
  {
    id: 'fruit_starberry',
    step: 21,
    category: 'fruit',
    title: 'Crimson Starberry Bush',
    khmerLabel: 'ផ្លែឈើ · ផ្លែ Starberry ក្រហម',
    robloxCustomName: 'Crop_Starberry',
    assetIdSlot: 'AssetIds.Crops.Starberry',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/fruits/Crop_Starberry.glb',
    specs: 'Potted Crop · Ground Y = 0 · 2.5k–4.5k tris · Ruby Glowing Berries',
    image: '/previews/isolated/fruit_starberry.jpg',
    imageDownloadName: '21_fruit_starberry.jpg',
    prompt: `Create a stylized 3D potted fruit shrub model matching the reference image: "Crimson Starberry Bush".
- Style: Stylized PBR low-poly Roblox fantasy greenhouse prop (~2,500–4,500 triangles), carved round dark pot, thorny ruby stems, crisp green leaves, and glowing scarlet starberries.
- Structure & Parts: Carved circular planter pot, upright branching red-wood stem with serrated emerald leaves, and hanging luminous faceted ruby-red berries tipped with golden dew glow.
- Technical Requirements for Roblox GLB: Upright +Y axis, pot bottom grounded at Y = 0, centered X = 0 and Z = 0, watertight clean meshes. Export cleanly as binary .glb.`,
  },
  {
    id: 'fruit_starfruit',
    step: 22,
    category: 'fruit',
    title: 'Luminous Starfruit Tree',
    khmerLabel: 'ផ្លែឈើ · ផ្កាយមាស Starfruit',
    robloxCustomName: 'Crop_Starfruit',
    assetIdSlot: 'AssetIds.Crops.Starfruit',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/fruits/Crop_Starfruit.glb',
    specs: 'Potted Crop · Ground Y = 0 · 2.5k–4.5k tris · Glowing Golden Stars',
    image: '/previews/isolated/fruit_starfruit.jpg',
    imageDownloadName: '22_fruit_starfruit.jpg',
    prompt: `Create a stylized 3D potted magical fruit tree matching the reference image: "Luminous Starfruit Tree".
- Style: Stylized PBR low-poly Roblox fantasy greenhouse prop (~2,500–4,500 triangles), carved wood planter embossed with a gold star badge, green leafy branches, and glowing five-pointed star fruits.
- Structure & Parts: Short ornamental tree trunk in carved wooden pot, delicate green leaf sprays and tiny peach blossoms, holding three large bright glowing golden five-pointed starfruits.
- Technical Requirements for Roblox GLB: Upright +Y axis, pot bottom grounded at Y = 0, centered X = 0 and Z = 0, emissive warm gold stars, watertight mesh. Export cleanly as binary .glb.`,
  },
  {
    id: 'fruit_rainbow_rose',
    step: 23,
    category: 'fruit',
    title: 'Prism Rainbow Rose',
    khmerLabel: 'ផ្កាសួគ៌ · កុលាបឥន្ទធនូ RainbowRose',
    robloxCustomName: 'Crop_RainbowRose',
    assetIdSlot: 'AssetIds.Crops.RainbowRose',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/fruits/Crop_RainbowRose.glb',
    specs: 'Potted Crop · Ground Y = 0 · 2.5k–5k tris · Iridescent Violet-Cyan Petals',
    image: '/previews/isolated/fruit_rainbow_rose.jpg',
    imageDownloadName: '23_fruit_rainbow_rose.jpg',
    prompt: `Create a stylized 3D potted botanical flower model matching the reference image: "Prism Rainbow Rose".
- Style: Stylized PBR low-poly Roblox cozy fantasy aesthetic (~2,500–5,000 triangles), rich carved wooden planter bowl, iridescent shimmering violet-teal petals, and crystalline rose leaves.
- Structure & Parts: Carved circular rosewood pot filled with dark soil, sturdy thorny stem with colorful turquoise-magenta veined leaves, crowned with one large sculpted multi-petal rainbow rose blossom.
- Technical Requirements for Roblox GLB: Upright +Y axis, pot grounded at Y = 0, centered X = 0 and Z = 0, clean watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'fruit_crystalvine',
    step: 24,
    category: 'fruit',
    title: 'Sapphire Crystalvine Spire',
    khmerLabel: 'ផ្លែឈើ Epic · ដើមគ្រីស្តាល់ Crystalvine',
    robloxCustomName: 'Crop_Crystalvine',
    assetIdSlot: 'AssetIds.Crops.Crystalvine',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/fruits/Crop_Crystalvine.glb',
    specs: 'Potted Epic Crop · Ground Y = 0 · 3k–5k tris · Faceted Cobalt Crystal',
    image: '/previews/isolated/fruit_crystalvine.jpg',
    imageDownloadName: '24_fruit_crystalvine.jpg',
    prompt: `Create a stylized 3D potted crystal plant model matching the reference image: "Sapphire Crystalvine Spire".
- Style: Stylized PBR low-poly Roblox fantasy aesthetic (~3,000–5,000 triangles), dark carved stone pot, twisted wooden lattice vine, and tall faceted glowing cobalt-blue crystal spires.
- Structure & Parts: Carved dark pot with sapphire crystal crest, intertwining woody vines wrapped around vertical tall faceted electric-blue crystal prisms and frosty crystal berry buds.
- Technical Requirements for Roblox GLB: Upright +Y axis, pot grounded at Y = 0, centered X = 0 and Z = 0, translucent glowing blue crystals, watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'fruit_galaxygrape',
    step: 25,
    category: 'fruit',
    title: 'Cosmic Galaxygrape Trellis',
    khmerLabel: 'ផ្លែឈើ Mythic · ទំពាំងបាយជូរ Galaxygrape',
    robloxCustomName: 'Crop_Galaxygrape',
    assetIdSlot: 'AssetIds.Crops.Galaxygrape',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/fruits/Crop_Galaxygrape.glb',
    specs: 'Potted Legendary Crop · Ground Y = 0 · 3k–5.5k tris · Starfield Nebula Grapes',
    image: '/previews/isolated/fruit_galaxygrape.jpg',
    imageDownloadName: '25_fruit_galaxygrape.jpg',
    prompt: `Create a stylized 3D potted Legendary cosmic grape vine matching the reference image: "Cosmic Galaxygrape Trellis".
- Style: Stylized PBR low-poly Roblox fantasy aesthetic (~3,000–5,500 triangles), sculpted wooden planter pot, arched wooden trellis frame, and glowing starry galaxy-purple grape clusters.
- Structure & Parts: Round carved pot with soil bed, small wooden garden trellis lattice, curling violet tendrils studded with star blossoms, star-dusted cosmic purple grape leaves, and three heavy glowing nebula-purple grape bunches.
- Technical Requirements for Roblox GLB: Upright +Y axis, pot grounded at Y = 0, centered X = 0 and Z = 0, clean watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'ore_sky_copper',
    step: 26,
    category: 'fruit',
    title: 'Sky Copper Ore Vein',
    khmerLabel: 'រ៉ែ Quarry ទី ១ · SkyCopper',
    robloxCustomName: 'Ore_SkyCopper',
    assetIdSlot: 'AssetIds.Ores.SkyCopper',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/ores/Ore_SkyCopper.glb',
    specs: 'Quarry Ore Node · Ground Y = 0 · 1.5k–3k tris · Matte Slate & Metallic Copper',
    image: '/previews/isolated/ore_sky_copper.jpg',
    imageDownloadName: '26_ore_sky_copper.jpg',
    prompt: `Create a stylized 3D mining rock ore node matching the reference image: "Sky Copper Ore Vein".
- Style: Stylized PBR low-poly Roblox mining quarry rock (~1,500–3,000 triangles), chunky matte dark stone boulder embedded with gleaming metallic rose-copper ore nuggets.
- Structure & Parts: Craggy polygonal gray stone base studded with raw warm metallic copper ore clusters sticking neatly out from top and sides.
- Technical Requirements for Roblox GLB: Flat bottom sitting at Y = 0, centered X = 0 and Z = 0, clean watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'ore_sunstone',
    step: 27,
    category: 'fruit',
    title: 'Sunstone Amber Ore',
    khmerLabel: 'រ៉ែ Quarry ទី ២ · Sunstone',
    robloxCustomName: 'Ore_Sunstone',
    assetIdSlot: 'AssetIds.Ores.Sunstone',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/ores/Ore_Sunstone.glb',
    specs: 'Quarry Ore Node · Ground Y = 0 · 1.5k–3k tris · Glowing Golden Amber',
    image: '/previews/isolated/ore_sunstone.jpg',
    imageDownloadName: '27_ore_sunstone.jpg',
    prompt: `Create a stylized 3D glowing mineral nugget matching the reference image: "Sunstone Amber Ore".
- Style: Stylized PBR low-poly Roblox fantasy mineral node (~1,500–3,000 triangles), faceted translucent golden honey-amber crystal rock with warm inner solar glow.
- Structure & Parts: Large rounded-faceted golden amber stone boulder with glowing magma-gold inner core and a couple of tiny amber shard pebbles beside its base.
- Technical Requirements for Roblox GLB: Grounded flat at Y = 0, centered X = 0 and Z = 0, subtle warm amber emission, clean watertight geometry. Export cleanly as binary .glb.`,
  },
  {
    id: 'ore_star_crystal',
    step: 28,
    category: 'fruit',
    title: 'Star Crystal Cluster',
    khmerLabel: 'រ៉ែ Quarry ទី ៣ · StarCrystal',
    robloxCustomName: 'Ore_StarCrystal',
    assetIdSlot: 'AssetIds.Ores.StarCrystal',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/ores/Ore_StarCrystal.glb',
    specs: 'Quarry Ore Node · Ground Y = 0 · 1.8k–3.5k tris · Luminous Ice Cyan',
    image: '/previews/isolated/ore_star_crystal.jpg',
    imageDownloadName: '28_ore_star_crystal.jpg',
    prompt: `Create a stylized 3D mining crystal cluster matching the reference image: "Star Crystal Cluster".
- Style: Stylized PBR low-poly Roblox fantasy RPG ore node (~1,800–3,500 triangles), craggy stone base with sharp hexagonal glowing sky-cyan quartz crystal spires.
- Structure & Parts: Dark gray rocky base holding a tall angled bundle of six glowing cyan hexagonal crystal spires with crisp beveled faces.
- Technical Requirements for Roblox GLB: Upright +Y axis, flat bottom grounded at Y = 0, centered X = 0 and Z = 0, subtle cyan crystal luminescence. Export cleanly as binary .glb.`,
  },
  {
    id: 'ore_azure_mithril',
    step: 29,
    category: 'fruit',
    title: 'Azure Mithril Cluster',
    khmerLabel: 'រ៉ែ Quarry ទី ៤ · AzureMithril',
    robloxCustomName: 'Ore_AzureMithril',
    assetIdSlot: 'AssetIds.Ores.AzureMithril',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/ores/Ore_AzureMithril.glb',
    specs: 'Quarry Ore Node · Ground Y = 0 · 1.8k–3.5k tris · Deep Cobalt Mithril',
    image: '/previews/isolated/ore_azure_mithril.jpg',
    imageDownloadName: '29_ore_azure_mithril.jpg',
    prompt: `Create a stylized 3D Epic mining crystal cluster matching the reference image: "Azure Mithril Cluster".
- Style: Stylized PBR low-poly Roblox fantasy RPG ore node (~1,800–3,500 triangles), dark rock matrix embedded with crisp royal-cobalt metallic blue crystal spires.
- Structure & Parts: Compact cluster of bold geometric deep sapphire-blue hexagonal crystal shards sprouting out of a dark slate mineral bed.
- Technical Requirements for Roblox GLB: Upright +Y axis, grounded flat at Y = 0, centered X = 0 and Z = 0, clean watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'ore_void_obsidian',
    step: 30,
    category: 'fruit',
    title: 'Void Obsidian Cluster',
    khmerLabel: 'រ៉ែ Quarry ទី ៥ · VoidObsidian',
    robloxCustomName: 'Ore_VoidObsidian',
    assetIdSlot: 'AssetIds.Ores.VoidObsidian',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/ores/Ore_VoidObsidian.glb',
    specs: 'Quarry Ore Node · Ground Y = 0 · 1.8k–3.5k tris · Obsidian & Violet Glow',
    image: '/previews/isolated/ore_void_obsidian.jpg',
    imageDownloadName: '30_ore_void_obsidian.jpg',
    prompt: `Create a stylized 3D Legendary mining crystal cluster matching the reference image: "Void Obsidian Cluster".
- Style: Stylized PBR low-poly Roblox fantasy RPG ore node (~1,800–3,500 triangles), glossy jet-black volcanic obsidian blades edged with glowing ultraviolet purple seams.
- Structure & Parts: Sharp jagged dark obsidian crystal spires jutting upward from a dark stone core with glowing purple highlights along faceted edges.
- Technical Requirements for Roblox GLB: Upright +Y axis, flat bottom at Y = 0, centered X = 0 and Z = 0, clean watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'ore_aetherium',
    step: 31,
    category: 'fruit',
    title: 'Aetherium Core Cluster',
    khmerLabel: 'រ៉ែ Quarry ទី ៦ · Aetherium Mythic',
    robloxCustomName: 'Ore_Aetherium',
    assetIdSlot: 'AssetIds.Ores.Aetherium',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/ores/Ore_Aetherium.glb',
    specs: 'Quarry Ore Node · Ground Y = 0 · 2k–4k tris · Neon Magenta Aether',
    image: '/previews/isolated/ore_aetherium.jpg',
    imageDownloadName: '31_ore_aetherium.jpg',
    prompt: `Create a stylized 3D Mythic crystal ore cluster matching the reference image: "Aetherium Core Cluster".
- Style: Stylized PBR low-poly Roblox fantasy RPG ore node (~2,000–4,000 triangles), translucent glowing neon magenta-pink hexagonal crystal spires emerging from purple mineral stone.
- Structure & Parts: Tall central glowing magenta crystal column flanked by four smaller bright pink faceted spires on a rocky violet crystal cluster base.
- Technical Requirements for Roblox GLB: Upright +Y axis, flat bottom grounded at Y = 0, centered X = 0 and Z = 0, glowing emissive magenta surfaces. Export cleanly as binary .glb.`,
  },

  // ═══════════════════════════════════════════════════════════════════════════
  // 5. HOUSES, CONSERVATORY & WORLD STATIONS (6 Items -> DesignArena GLBs)
  // ═══════════════════════════════════════════════════════════════════════════
  {
    id: 'structure_greenhouse',
    step: 32,
    category: 'house',
    title: 'Victorian Sky Conservatory',
    khmerLabel: 'សំណង់មេ · ផ្ទះកញ្ចក់មេ Conservatory',
    robloxCustomName: 'Conservatory',
    assetIdSlot: 'AssetIds.Conservatory.Model',
    defaultDone: false,
    sourceLabel: 'បង្កើតថ្មី (លុប OBJ ចាស់រួច) · រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/greenhouse/Conservatory.glb',
    specs: 'Architecture · Entrance -Z · Ground Y = 0 · 6k–10k tris',
    image: regenSkyConservatoryImg,
    imageDownloadName: '32_victorian_sky_conservatory.jpg',
    prompt: `Create a stylized 3D game-ready botanical Conservatory building matching the reference image: "Victorian Sky Conservatory".
- Style: Stylized PBR low-poly Roblox cozy fantasy architecture (~6,000–10,000 triangles), cream carved stone foundation, dark botanical green wrought-iron filigree arches, and translucent pastel cyan glass dome panes.
- Structure & Parts: Rectangular cream stone base with carved relief, ornate dark wrought-iron framed glass walls and curved skylight roof topped by a rounded glass cupola and golden spire finial, plus arched stone entrance doorway with double wooden doors, twin glowing brass lanterns, stone stairs, and flower urns.
- Technical Requirements for Roblox GLB: Front door facing -Z axis, flat stone steps grounded at Y = 0, centered X = 0 and Z = 0, clean watertight solids with semi-transparent glass panes. Export cleanly as binary .glb.`,
  },
  {
    id: 'house_sky_palace',
    step: 33,
    category: 'house',
    title: 'Celestial Sky Palace (Lv.10 House)',
    khmerLabel: 'ផ្ទះ Lv.10 · វាំងមេឃ Celestial Sky Palace',
    robloxCustomName: 'House_SkyPalace',
    assetIdSlot: 'AssetIds.Houses.SkyPalace',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/houses/House_SkyPalace.glb',
    specs: 'Personal Villa Lv.10 · Entrance -Z · 8k–12k tris · White Marble & Gold Halo',
    image: '/previews/isolated/house_sky_palace.jpg',
    imageDownloadName: '33_house_celestial_sky_palace.jpg',
    prompt: `Create a stylized 3D game-ready Mythic personal Sky Villa palace matching the reference image: "Celestial Sky Palace".
- Style: Stylized PBR low-poly Roblox fantasy architecture (~8,000–12,000 triangles), gleaming ivory-white marble terraces, golden filigree railings, arched glass conservatory roof dome, and a floating glowing golden palace halo ring above the dome.
- Structure & Parts: Multi-tiered white marble mansion with central grand glass conservatory archway, hanging golden chandelier inside, twin flanking corner lookout towers with royal flags, front courtyard fountain plaza with marble balustrades and cypress trees, and floating golden rune halo crown above the central glass dome.
- Technical Requirements for Roblox GLB: Front courtyard stairs facing -Z axis, bottom base grounded at Y = 0, centered X = 0 and Z = 0, clean modular solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'house_sky_villa_starter',
    step: 34,
    category: 'house',
    title: 'Sky Villa Sanctuary & Garden Island',
    khmerLabel: 'ផ្ទះ & កោះដាំដុះ · Starter Villa & Plots',
    robloxCustomName: 'House_SkyVillaStarter',
    assetIdSlot: 'AssetIds.Houses.SkyVillaStarter',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/houses/House_SkyVillaStarter.glb',
    specs: 'Personal Island House · 6k–10k tris · Cottage + Raised Planter Plots',
    image: '/previews/isolated/house_sky_sanctuary.jpg',
    imageDownloadName: '34_house_sky_villa_sanctuary.jpg',
    prompt: `Create a stylized 3D floating sky sanctuary cottage and garden terrace model inspired by the reference image: "Sky Villa Sanctuary".
- Style: Stylized PBR low-poly Roblox cozy sky farming island (~6,000–10,000 triangles), lush emerald grass top terrace over layered rocky floating cliff underside, cozy stone-and-timber cottage beside a domed iron-glass greenhouse and raised wooden garden plot boxes.
- Structure & Parts: Floating sky island platform with stone cliff underside, cute timber garden cottage with teal shingled gable roof, raised wooden border garden beds planted with glowing golden crops and purple flowers, wooden boardwalk path, and lush green trees.
- Technical Requirements for Roblox GLB: Upright +Y axis, main terrace top aligned cleanly flat for character walking, centered X = 0 and Z = 0, watertight clean geometry. Export cleanly as binary .glb.`,
  },
  {
    id: 'world_delivery_cart',
    step: 35,
    category: 'house',
    title: 'Golden Delivery Cart & Jam Crates',
    khmerLabel: 'សម្ភារៈកោះ · រទេះមាស Golden Delivery Cart',
    robloxCustomName: 'World_DeliveryCart',
    assetIdSlot: 'AssetIds.WorldProps.DeliveryCart',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/world/World_DeliveryCart.glb',
    specs: 'World Cart Prop · Front -Z · 3k–5k tris · Oak Wood, Gold Wings & Crates',
    image: '/previews/isolated/kit_delivery_cart.jpg',
    imageDownloadName: '35_world_golden_delivery_cart.jpg',
    prompt: `Create a stylized 3D game cart prop matching the reference image: "Golden Delivery Cart".
- Style: Stylized PBR low-poly Roblox cozy fantasy aesthetic (~3,000–5,000 triangles), rich warm walnut wood planks trimmed with bright brushed gold frame and emblem.
- Structure & Parts: Sturdy four-wheeled wooden cargo wagon with golden spoked wheels, front pulling handle bar, ornate winged golden crown emblem mounted cleanly on the side planks, loaded neatly with glowing purple galaxy and golden harvest crates strapped inside.
- Technical Requirements for Roblox GLB: Front handle facing -Z axis, four wheels resting cleanly on ground Y = 0, centered X = 0 and Z = 0, watertight solid mesh. Export cleanly as binary .glb.`,
  },
  {
    id: 'world_door_portal',
    step: 36,
    category: 'house',
    title: 'White World Door Portal',
    khmerLabel: 'សំណង់ Lobby · ទ្វារឆ្លងភព White World Door',
    robloxCustomName: 'World_DoorPortal',
    assetIdSlot: 'AssetIds.WorldProps.WorldDoor',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/world/World_DoorPortal.glb',
    specs: 'Lobby Portal · Facing -Z · Ground Y = 0 · 2.5k–4.5k tris · Luminous White',
    image: '/previews/isolated/kit_world_door.jpg',
    imageDownloadName: '36_world_door_portal.jpg',
    prompt: `Create a stylized 3D glowing sky gateway arch matching the reference image: "White World Door Portal".
- Style: Stylized PBR low-poly Roblox Growtopia-inspired portal monument (~2,500–4,500 triangles), crisp alabaster white sculpted stone frame inlaid with bright glowing cyan-white diamond runes.
- Structure & Parts: Ornate stepped semicircular stone pedestal base, tall beveled white portal arch frame flanked by twin glowing diamond keystones and vertical light strips, framing a swirling luminous monochrome vortex portal plane inside the archway.
- Technical Requirements for Roblox GLB: Front steps facing -Z axis, bottom pedestal flat at Y = 0, centered X = 0 and Z = 0, clean watertight solids. Export cleanly as binary .glb.`,
  },
  {
    id: 'world_blacksmith_forge',
    step: 37,
    category: 'house',
    title: 'Blacksmith Forge & Anvil',
    khmerLabel: 'សំណង់ Lobby · រោងជាងដំដែក Blacksmith Forge',
    robloxCustomName: 'World_BlacksmithForge',
    assetIdSlot: 'AssetIds.WorldProps.BlacksmithForge',
    defaultDone: false,
    sourceLabel: 'រង់ចាំ DesignArena (.glb)',
    workspacePath: 'assets_export/world/World_BlacksmithForge.glb',
    specs: 'Lobby Station · Front -Z · Ground Y = 0 · 3k–5.5k tris · Glowing Hearth',
    image: '/previews/isolated/kit_blacksmith_forge.jpg',
    imageDownloadName: '37_world_blacksmith_forge.jpg',
    prompt: `Create a stylized 3D crafting station diorama matching the reference image: "Blacksmith Forge & Anvil".
- Style: Stylized PBR low-poly Roblox fantasy RPG workshop (~3,000–5,500 triangles), beveled dark slate stone chimney furnace with bright glowing molten-amber hearth fire, heavy forged steel anvil, and wooden water quench barrel.
- Structure & Parts: Compact stone platform base, arched stone blacksmith furnace with tapered chimney stack and glowing fiery hearth bed with tongs, classic horned steel anvil beside the hearth holding a glowing hot ingot, and oak quench bucket with hammer.
- Technical Requirements for Roblox GLB: Front anvil/hearth facing -Z axis, base grounded cleanly at Y = 0, centered X = 0 and Z = 0, watertight clean geometry. Export cleanly as binary .glb.`,
  },
];

export const STUDIO_GALLERY_SHEETS: GallerySheetItem[] = [
  {
    id: 'g_boss_trio',
    kind: 'Studio Concept',
    title: 'East Citadel Boss Trio',
    caption: 'Elder Crystal Golem, Ignis Sky Wyrm & Void Aether Overlord art direction.',
    image: proBossTrioImg,
  },
  {
    id: 'g_companions',
    kind: 'Studio Concept',
    title: 'Companion Pet Lineup',
    caption: 'Sky Fairy, Crystal Wolf, Emerald Owl, Golden Griffin & Solar Phoenix silhouettes.',
    image: proCompanionLineupImg,
  },
  {
    id: 'g_dragons',
    kind: 'Studio Concept',
    title: 'Dragon Lineage Study',
    caption: 'Night Drake, Crimson Sky Dragon & Aether Void Wyrm anatomical posture.',
    image: proDragonStudyImg,
  },
  {
    id: 'g_ores_tools',
    kind: 'Studio Concept',
    title: 'Ores & 25-Tier Forged Gear',
    caption: 'Mining Quarry crystal nodes plus Watering Can, Pickaxe, Blade & Basket.',
    image: proOresToolsImg,
  },
  {
    id: 'g_crops',
    kind: 'Studio Concept',
    title: '20 Botanical Sky Crops',
    caption: 'Conservatory planter beds with Golden & Galaxy mutation variants.',
    image: proBotanicalCropsImg,
  },
  {
    id: 'g_palace',
    kind: 'Studio Concept',
    title: 'Lv.10 Celestial Sky Palace',
    caption: 'Personal upgradable Sky Villa mansion tiers.',
    image: proSkyPalaceImg,
  },
  {
    id: 'g_icon',
    kind: 'Roblox Hub Art',
    title: 'Game Icon Concept (512×512)',
    caption: 'Square experience icon candidate.',
    image: skyGameIconImg,
  },
  {
    id: 'g_thumb',
    kind: 'Roblox Hub Art',
    title: 'World Thumbnail (16:9)',
    caption: 'Sky Greenhouse island world banner.',
    image: skyWorldThumbnailImg,
  },
];
