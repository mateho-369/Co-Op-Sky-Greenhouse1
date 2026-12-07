# PHASE 0 — AUDIT & INVENTORY
### Co-Op Sky Greenhouse · `roblox-repo/` (Rojo → Roblox Studio)

> ឯកសារនេះជា **ឯកសារអានតែប៉ុណ្ណោះ** (documentation only)។ ខ្ញុំ **មិនបានកែ code ណាមួយ** ក្នុង Phase 0 ទេ។
> ថ្ងៃធ្វើ audit: 2026-12-07 · Branch: `arena/dd164633-co-op-sky-greenhouse1` · Base commit: `3773daf`

---

## 0. សេចក្តីសង្ខេប (សម្រាប់អាន 1 នាទី)

- ហ្គេមនេះ **សាងសង់ពិភពលោកទាំងអស់ដោយ code** (runtime) មិនមែនដោយដៃក្នុង Studio ទេ។ ឯកសារ place (`SkyGreenhouse.rbxlx`) មានតែ 1 Part មួយ (`CloudSeaFloor`)។
- ដូច្នេះ **ការកែរូបរាង = កែលេខ/ទម្រង់ក្នុង `.luau`**។ មិនខូច Rojo mapping បើយើងកែតែខាងក្នុង function ដែលមានស្រាប់។
- គ្រប់របស់ដែលអ្នកលេងឃើញ សុទ្ធតែធ្វើពី **`Part` / `WedgePart` / `CornerWedgePart` + `SpecialMesh`**។ គ្មាន `MeshPart`, `Texture`, `SurfaceAppearance`, `MaterialVariant` ណាមួយទេ។ នេះជាមូលហេតុចម្បងដែលរូបរាងមើលទៅ "ប្លុកពណ៌តែមួយ"។
- ពិន្ទុមធ្យមទូទៅ (ការប៉ាន់ស្មានពីការអាន code): **~5.7 / 10**។ របស់ល្អបំផុត៖ ដំណាំ (crops), ore nodes, forge, pets, HUD។ របស់ខ្សោយបំផុត៖ សំឡេង (1/10), ពពក, ដីកោះ (underside), VFX ភ្លៀង។
- **របស់ដែលខ្វះទាំងស្រុង៖ "Sanctuary monument"**។ ក្នុង `roblox-repo/` គ្មាន monument នេះទេ — មានតែ **ឈ្មោះ** នៅក្នុង config/UI។ នៅក្នុង preview WebGL (`src/game/world3d.ts`) មាន "Sky Dragon Sanctuary Monument" តែហ្គេម Roblox ពិតមិនមាន។

---

## 1. របៀប audit និងដែនកំណត់ (សំខាន់)

| ស្ថានភាព | អត្ថន័យ |
|---|---|
| **VERIFIED** | ខ្ញុំបានអាន code ផ្ទាល់ ហើយឃើញបន្ទាត់នោះពិតៗ |
| **NOT VERIFIED** | ខ្ញុំ **មិនបានបើក Roblox Studio** ដូច្នេះមិនដឹងថាវាមើលទៅយ៉ាងណាពិតប្រាកដ ឬ performance យ៉ាងណា |

- **ពិន្ទុ 1–10 ក្នុងឯកសារនេះ គឺជាការប៉ាន់ស្មានពីការអាន code** (ចំនួន Part, Material, ពណ៌, ទម្រង់) — **NOT VERIFIED** ដោយភ្នែក។
- ខ្ញុំ **មិនបានរត់** `npm run check` (Luau syntax check), មិនបាន build `.rbxlx`, មិនបាន playtest។
- ចំនួន Part ខាងក្រោមជា **ការគណនាពី loop ក្នុង code** — មិនបានរាប់ក្នុង Studio (NOT VERIFIED)។

---

## 2. ផែនទីគម្រោង

### 2.1 Rojo mapping — `roblox-repo/default.project.json` (VERIFIED)

| Roblox service | អ្វីខ្លះ |
|---|---|
| `ReplicatedStorage/Config` | `GameConfig.luau` (1,613 បន្ទាត់) = មជ្ឈមណ្ឌលលេខ និងពណ៌ទាំងអស់ |
| `ReplicatedStorage/Modules` | `ClientAudio`, `ClientRemotes`, `FloatingPopup` |
| `ServerScriptService` | 18 ឯកសារ — `RemoteManager`, `SculptUtil`, `DataManager`, `TeamSessionManager`, `WeatherManager`, `FarmManager`, `SeedShopManager`, `DeliveryCartManager`, `MonetizationManager`, `WorldManager`, `WorldStoreManager`, `TradeManager`, `PetManager`, `LandManager`, `MiningCraftingManager`, `BossManager`, `WorldVisitManager`, `ToolManager` |
| `StarterPlayer/StarterPlayerScripts` | `FarmVisuals` (client), `MainHUD` (client), `WeatherVisuals` (client) |

### 2.2 ពិភពលោកសាងសង់ដោយអ្វី? (VERIFIED)

`scripts/build-rbxlx.js` បង្កើត `SkyGreenhouse.rbxlx` ហើយក្នុងឯកសារ place មានតែ៖

- `Workspace.CloudSeaFloor` — Part 1024×8×1024 នៅ Y = -20 (ជាន់ក្រោមចុងក្រោយ)
- `Camera`, `Lighting` (Brightness 2.75, ClockTime 14, GlobalShadows, Technology 2), `Sky` (ទទេ)

បន្ទាប់មក server scripts សាងសង់អ្វីៗនៅ runtime៖ `FarmManager.Init()` ហៅ `ensureIsland()`, `ensurePlots()`, `ensureGreenhouseRoof()`; `WorldManager.Init()` ហៅ `buildLobby/buildBridge/buildWorldStore/buildTradePosts()`; `LandManager`, `MiningCraftingManager`, `BossManager`, `DeliveryCartManager`, `WorldVisitManager`, `SeedShopManager` ក៏ដូចគ្នា (VERIFIED ដោយការអាន `Init` និង `ensure*/build*` function)។

**ន័យវា:** បើអ្នកលេង join server → script បង្កើត Part ថ្មីរាល់ដង។ ដូច្នេះ "កែរូបរាង" = កែ Parameter ក្នុង function ទាំងនោះ។

### 2.3 ចំនួន Part ប្រហែល (ការប៉ាន់ស្មានពី code — NOT VERIFIED)

| តំបន់ | Part ប្រហែល |
|---|---|
| កោះមេ + decor (របង, ផ្លូវ, ដើមឈើ, ចង្កៀង, ពពក) | ~250 |
| ដំបូល Conservatory + របង | ~180 |
| 8 planters × ~18 Part | ~145 |
| Quarry + 12 ore nodes | ~260 |
| Boss citadel | ~80 |
| Lobby + bridge + store + trade | ~240 |
| ផ្សេងៗ (juicer, cart, stalls, public worlds) | ~200 |
| **សរុបឋិតិវន្ត (មិនរាប់ villa/pets/VFX)** | **~1,350** |

បន្ថែម៖ villa 1 ខ្នង ~80–150 Part/អ្នកលេង, pet 1 ដួង ~40–70 Part/អ្នកលេង, ភ្លៀង ~1,000 Part ពេលកំពុងធ្លាក់។

---

## 3. INVENTORY — របស់ទាំងអស់ដែលអ្នកលេងឃើញ

> ពិន្ទុ = ការប៉ាន់ស្មានពី code (NOT VERIFIED ដោយភ្នែក)

### A. ដី និងផ្ទៃកោះ

| # | របស់ | សាងនៅ (file → function) | រូបរាងបច្ចុប្បន្ន (1 ប្រយោគ) | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| A1 | កោះមេ SkyIsland | `FarmManager.server.luau` → `ensureIsland` | Part ស្មៅ 140×8×140 រាបស្មើ បន្ថែម 2 ស្រទាប់ថ្មក្រោម | **4** | មើលពីចម្ងាយឃើញជា "បន្ទះសំប៉ែត" គ្មានជ្រុងថ្ម គ្មាន silhouette |
| A2 | របងជុំវិញកោះ (56 ដុំ + 8 សសរ) | `ensureIsland` | ដុំប្រអប់ទំហំដូចគ្នា ដាក់ជារង្វង់ + មួកមាស | **5** | ដដែលៗ, គ្មានរបារភ្ជាប់, មួកមាសមើលទៅដូចប្រដាប់ក្មេងលេង |
| A3 | ផ្លាហ្សាពេលកើត (Spawn Plaza) | `ensureIsland` | 3 ស៊ីឡាំងត្រួតគ្នា + រង្វង់មាស + មេដាយ | **5** | រាបស្មើសុទ្ធ គ្មានក្បូរក្បាច់ គ្មានចំណុចទាក់ទាញភ្នែក |
| A4 | ផ្លូវថ្ម (walkways/paths) | `ensureIsland` | បន្ទះកម្រាស់ 0.35 studs ពណ៌ថ្ម | **5** | គែមស្តើងពេក, បន្ទះជាន់គ្នាអាចញ័រ (z-fighting) |
| A5 | ក្លោងទ្វារស្វាគមន៍ (Z=-64) | `ensureIsland` | សសរឈើ 2 + ធ្នឹមឈើ + ផ្ទាំងខ្មៅ | **6** | ខ្លី ធំ និងសំប៉ែត, គ្មានដែករចនា (ironwork) |
| A6 | ដើមឈើ ×5 | `FarmManager` → `buildTree` | ដើមប្រអប់ + 2–3 ស្វ៊ែរស្មៅ | **5** | ដើមឈើដូចគ្នាទាំងអស់, គ្មានកម្រិតពណ៌ស្លឹក |
| A7 | គល់ផ្កា ×4 | `buildFlowerPatch` | ស្វ៊ែរតូចៗពណ៌ភ្លឺ | **4** | មើលទៅដូចគ្រាប់បាល់ពណ៌ មិនដូចផ្កា |
| A8 | ពុកចង្កា (bushes) ×2 | `buildBush` | 2–3 ស្វ៊ែរបៃតង | **4** | គ្មានរូបរាង, គ្មានស្រមោលបែងចែក |
| A9 | សសរចង្កៀង ×6 | `buildLanternPost` | សសរដែក + ស្វ៊ែរ Neon + PointLight | **6** | អំពូលធំពេក, ពេលយប់ភ្លឺខ្លាំង |
| A10 | កៅអីសួន ×4 | `ensureIsland` (inline) | បន្ទះអង្គុយ + បន្ទះខ្នង + ជើង 2 | **5** | ប្រអប់សំប៉ែត, គ្មានក្បូរឈើ |
| A11 | ពពកក្រោមកោះ ×7 | `ensureIsland` | ស្វ៊ែរធំ 28×12×22 រលោង | **4** | មើលទៅដូចបាល់ប្លាស្ទិករលោង មិនដូចពពក |
| A12 | Lighting + post FX | `ensureIsland` (ចុងក្រោយ) | Brightness 2.35, ClockTime 9.8, Bloom 0.22, SunRays 0.09, DOF, Atmosphere density 0.22 | **6.5** | តម្លៃ Lighting ត្រូវបានកំណត់ 3 កន្លែងផ្សេងគ្នា (build script / FarmManager / WeatherVisuals) → ប្រកួតគ្នា |
| A13 | មេឃ (Sky) | `ensureIsland` → `CozySky` | Sky ទទេ កំណត់តែ SunAngularSize 14, StarCount 2400 | **5** | គ្មាន texture មេឃផ្ទាល់ខ្លួន → មេឃ Roblox ធម្មតា មិន "cozy premium" |

### B. Conservatory / ផ្ទះកញ្ចក់ (HERO BUILD)

| # | របស់ | សាងនៅ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| B1 | ដំបូលកញ្ចក់ (span 48×24, eave 9.5, pitch 18°) | `FarmManager` → `ensureGreenhouseRoof` | សសរដែក 8 + rafter + purlin + 6 បន្ទះកញ្ចក់ + ridge finial មាស | **6.5** | **គ្មានជញ្ជាំងកញ្ចក់** (បើកចំហ 4 ជ្រុង) និងកញ្ចក់ជាបន្ទះធំ 3 ដុំ → មិនអានថាជា "ផ្ទះកញ្ចក់" |
| B2 | ជញ្ជាំង / glazing bars | — | **មិនមាន** | **0** | ត្រូវបង្កើតថ្មី (ជាចំណែកនៃ B1) |
| B3 | របងឈើជុំវិញ | `ensureGreenhouseRoof` | របារ 2 + picket ឆ្លាស់ពណ៌ឈើ/ក្រែម | **5.5** | ពណ៌ឆ្លាស់ចម្លែក, picket ដូចគ្នាទាំងអស់ |
| B4 | ចង្កៀងព្យួរ ×4 | `ensureGreenhouseRoof` | ស្វ៊ែរ Neon + ច្រវាក់ + PointLight | **6.5** | ល្អ តែអំពូលធំ និងគ្មានស៊ុមដែក |

### C. ដំណាំ និងការលូតលាស់

| # | របស់ | សាងនៅ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| C1 | Planter (ដីដាំ) ×6–8 | `FarmManager` → `ensurePlots` | របារឈើ 4 + cap + សសរជ្រុង + finial មាស + spigot | **6** | ដីជា Part រាបស្មើមួយ, គ្មានសភាពសើម/ស្ងួត |
| C2 | ស្លាកឈ្មោះលើ planter | `ensurePlots` | BillboardGui ខ្មៅ + ស៊ុមមាស | **5.5** | អក្សរសាមញ្ញ, បិទបាំងដំណាំពេលនៅជិត |
| C3 | ដំណាំ 3 ដំណាក់កាល × 7 គ្រួសារ | `FarmVisuals.client.luau` → `buildCropModel` | Stem + leaf + fruit ដោយ Sphere/SpecialMesh, petal/crystal/grape ខុសៗគ្នា | **7** | ដំណាក់កាល 2→3 ផ្លាស់ភ្លាមៗ, គ្មាន animation, mutation គ្រាន់តែប្តូរពណ៌ |
| C4 | VFX ដំណាំទុំ | `buildCropModel` (stage 3) | Sparkles + ParticleEmitter + PointLight | **7.5** | ភ្លឺខ្លាំងបើដាំ 8 plot ព្រមគ្នា (8 PointLight) |
| C5 | រង្វង់ភាគរយលូតលាស់ | `FarmVisuals` → `buildRing` | BillboardGui 146×34 ជាមួយ fill bar | **6** | ធំ និងរាបស្មើ, មិនត្រូវ art direction |
| C6 | VFX ស្រោចទឹក / ប្រមូលផល / ដាំ | `spawnWaterSplash`, `spawnHarvestSparkles`, `spawnPlantBurst` | Part តូចៗ tween ឡើងលើ | **6** | Part-based, គ្មាន ParticleEmitter ស្តង់ដារ |

### D. ម៉ាស៊ីន និងទីផ្សារ

| # | របស់ | សាងនៅ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| D1 | Sky Juicer | `DeliveryCartManager` → `ensureMixer` | Plinth + deck ឈើ + boiler bronze + bowl កញ្ចក់ + core Neon + gear + gauge + spout + sign | **6.5** | រាងដូច "កំប៉ុង" ត្រួតៗ, គ្មានបំពង់, gauge ជាថាសសទទេ |
| D2 | Delivery Cart | `DeliveryCartManager` → `ensureCart` | Body ឈើ + bed + rail + canopy ឆ្នូត + 4 កង់ + hub មាស + ចង្កៀង 2 + ចង្កលេង | **6.5** | Body ជាប្រអប់ឈើសំប៉ែត, canopy ជាបន្ទះរាប |
| D3 | Rainbow Bridge (ខាងត្បូង) | `ensureMarket` | Deck + curb + bollard 10 + ឆ្នូតកញ្ចក់ 7 ពណ៌ + ពពកការពារ 16 | **6** | ឆ្នូតជាបន្ទះកញ្ចក់រាប, ពពកការពារមើលទៅដូចពងប៉ោង |
| D4 | Cloud Market | `ensureMarket` | Platform + arch + 4 stall + 2 urn + drop pad + lantern | **6** | ស្តង់ដូចគ្នាទាំងអស់, ទីផ្សារគ្មានអារម្មណ៍ "រវល់" |
| D5 | Seed Stall + Tool Upgrade Stall | `SeedShopManager` → `buildStand` | Plinth + counter + ជញ្ជាំង + awning ឆ្នូត Fabric + lantern + sign + tray | **6.5** | Awning ជា 3 បន្ទះធំ, គ្មានរចនាឈើលម្អិត |
| D6 | Arch ទីផ្សារ | `ensureMarket` | 2 plinth + 2 pillar + cap + header | **6** | ធម្មតា, គ្មានលម្អ |
| D7 | Crate (ប្រអប់ផ្លែឈើ) | `DeliveryCartManager.spawnCartCrate`, `FarmManager` | ប្រអប់ឈើ + frame + insert | **6** | គ្មាន label ផ្លែឈើ, គ្មានពណ៌តាមដំណាំច្បាស់ |

### E. Lobby

| # | របស់ | សាងនៅ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| E1 | Lobby platform | `WorldManager` → `buildLobby` | ស្មៅ 80×6×56 + cliff + របង 40 + ផ្លូវ + ដើមឈើ 4 + ផ្កា 16 (random) | **5.5** | ផ្កាដាក់ random (មិនស្មើ), ដើមឈើជាប្រអប់ |
| E2 | World Lock Monument | `buildLobby` | Plinth + តួសោមាស + keyhole Neon + shackle 3 | **5.5** | មើលទៅដូចប្រអប់មាស, មិនដូចសោ |
| E3 | White World Door | `buildLobby` | Plinth + frame Marble + core Neon + light + sign | **6** | Frame ជាបន្ទះរាប, គ្មានក្លោងធ្នូ |
| E4 | Lobby Bridge | `buildBridge` | Deck slate + curb + bollard + ឆ្នូត 7 | **5.5** | ដូច Rainbow Bridge តែគ្មានពណ៌ |
| E5 | World Store | `buildWorldStore` | Plinth + counter + panel + post + awning 3 ឆ្នូត + sign + orb 7 | **6** | ជាកន្លែងលក់បើកចំហ មិនមែនអគារ |
| E6 | Weather Shop kiosk | `buildWorldStore` | Plinth + counter + post 4 + canopy Fabric + sign | **6** | Canopy ជាបន្ទះរាប |
| E7 | Trade Post ×2 | `buildTradePosts` | Base + pillar 2 + scale + roof Fabric + sign | **5.5** | គ្មានទំនិញ/របស់លម្អ, ជញ្ជីងជាដំបង |
| E8 | Weather Machine Console | `WorldStoreManager` → `buildWeatherConsole` | Pedestal + metal body + Neon ball + billboard | **5.5** | សាមញ្ញពេក, មិនមើលទៅជា "ម៉ាស៊ីនអាកាសធាតុ" |

### F. Quarry, Forge, Boss

| # | របស់ | សាងនៅ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| F1 | Quarry island + bridge | `MiningCraftingManager` → `buildQuarryWorld` | Slab ថ្ម 52×6×52 + spire ក្រោម + ស្ពាន + ចង្កៀង | **6** | ដីរាបស្មើពណ៌ប្រផេះ គ្មានជាន់/រណ្តៅដូចអណ្តូងរ៉ែ |
| F2 | Forge + Anvil | `buildQuarryWorld` | Hearth Brick + hood + chimney + ember Neon + sparks + anvil + horn + barrel | **7** | ល្អបំផុតក្នុងហ្គេម តែតូច និងគ្មានរចនាថ្ម |
| F3 | Ore Node ×12 | `createOreNode` | Boulder Basalt + buttress 3 + crystal + mist + light + HUD bar | **7** | Boulder ដូចគ្នា 12 ដុំ, HUD Billboard ធ្ងន់លើទូរស័ព្ទ |
| F4 | Boss Citadel Arena | `BossManager` → `buildArenaWorld` | ស្ពាន obsidian + brazier + platform + ring + void core + pillar 6 + altar | **6** | វេទិការាបស្មើពណ៌ខ្មៅ, Neon ច្រើនពេក |
| F5 | Crystal Golem | `buildCrystalGolem` | Torso + ដៃ/ជើង articulated + crystal | **7** | គ្មាន animation asset, ផ្លាស់ទីដោយ CFrame ពី server |
| F6 | Ignis Sky Wyrm | `buildIgnisWyrmBoss` | Dragon ធំ articulated + wing + tail | **7** | ដូច F5 |
| F7 | Void Overlord | `buildVoidOverlord` | ដូច F5/F6 ពណ៌ស្វាយ | **7** | ដូច F5 |

### G. Pets, ដីបន្ថែម, Villa, ពិភពសាធារណៈ

| # | របស់ | សាងនៅ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| G1 | Pets 8 ប្រភេទ (fairy→void_dragon) | `PetManager` → `buildDragonRig`, `buildCompanionRig`, `buildPetModel` | ក articulated: ក neck S, horn, jaw, wing membrane, tail 5 segment | **7** | គ្រប់ប្រភេទ silhouette ដូចគ្នា, គ្មាន animation ពិត (Anchored + CFrame) |
| G2 | ដីបន្ថែម 8 កន្លែង | `LandManager` → `buildRegion`, `buildSkyPlot` | ស្មៅ+cliff+spire+core Neon+របង 28+ផ្លូវ | **5.5** | កោះទាំង 8 ចម្លងដូចគ្នា គ្មានចំណុចសម្គាល់ |
| G3 | Pylon តាម tier | `applyTierVisuals` | ប្រអប់ថ្ម + សសរ Neon ខ្ពស់តាម tier | **5.5** | គ្រាន់តែប្តូរពណ៌/កម្ពស់ |
| G4 | Player Villa (10 tier) | `WorldVisitManager` → `constructVillaModel` | Marble floor + column + roof (slate→glass) + cornice + spire + chandelier Lv6 + banner Lv8 + dome/fountain Lv9 + halo 20 ដុំ Lv10 | **6** | តួផ្ទះជាប្រអប់ + ដំបូល Wedge, គ្មានបង្អួច/ខាងក្នុង |
| G5 | Home Station | `buildHomeStation` | Plinth + Marble body + Neon orb + tag | **5.5** | ដូចគ្នាទាំងអស់ (6+ station) |
| G6 | ពិភពសាធារណៈ 3 | `buildPublicWorlds` | ស្មៅ + obelisk 4 + sign + return arch + plot | **5** | បីពិភពមើលទៅដូចគ្នា ខុសតែពណ៌ Neon |
| G7 | **Sanctuary Monument** | — | **មិនមានក្នុងហ្គេម Roblox** | **0** | ត្រូវសាងសង់ពីសូន្យ (មានតែក្នុង preview WebGL) |

### H. UI (MainHUD)

| # | របស់ | សាងនៅ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| H1 | Top bar + telemetry | `MainHUD.client.luau` | Frame slate + UIListLayout + តម្លៃ Coins/Gems/Combo/Weather/Party | **6.5** | ច្រើនជួរពេក លើទូរស័ព្ទតូច |
| H2 | Guide banner | `MainHUD` → `updateGuideBanner` | បន្ទះណែនាំមួយបន្ទាត់ | **6.5** | ល្អ តែគ្មាន icon ឬ progress |
| H3 | Boss HUD bar | `MainHUD` → `updateBossHud` | Track + fill ក្រហម + label + ប៊ូតុង F | **6** | ធម្មតា គ្មានស៊ុម rarity |
| H4 | Bottom dock (9 ប៊ូតុង) | `makeDockBtn` | ប៊ូតុង emoji + អក្សរ, UICorner + UIStroke | **6.5** | ប្រើ emoji ជា icon → ខុសគ្នាតាម device |
| H5 | Modal (shop/forge/boss/story/store/pets/trade) | `openModal` + `build*` | Header slate + sub-tab + ScrollingFrame + card | **6.5** | គ្មាន animation បើក/បិទ, card ធ្ងន់ពេក |
| H6 | Toast + floating popup | `showToast`, `FloatingPopup.luau` | បន្ទះខ្មៅ + border ពណ៌ + tween fade | **6** | ល្អ តែពណ៌ hardcode ខុសពី palette |
| H7 | Typography + icons | `THEME`, RARITY_COLORS | GothamBold + emoji | **5** | គ្មាន icon set ផ្ទាល់ខ្លួន, អក្សរខ្មែរ/ថៃអាចបាក់ |

### I. VFX, Lighting, Sound

| # | របស់ | សាងនៅ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| I1 | ភ្លៀង (BubbleRain/Rainbow/Galaxy) | `WeatherVisuals` → `spawnDroplet`, `startRain` | បង្កើត 12 Part រាល់ 0.1 វិនាទី + Tween ធ្លាក់ | **5** | **Part ប្រហែល ~1,000 រស់ព្រមគ្នា + tween 1,000** → ហានិភ័យធំលើទូរស័ព្ទ |
| I2 | Starfall | `spawnStar` | ស្វ៊ែរ Neon + Sparkles ធ្លាក់ | **5.5** | ដូចបាល់ធ្លាក់ គ្មានដាន (trail) |
| I3 | Sun + rays | `startSun` | ស្វ៊ែរ Neon 14 + 12 WedgePart វិល | **5** | Wedge រាបមើលឃើញជាបន្ទះ, មិនមែនពន្លឺ |
| I4 | មេអំបៅ 6 | `buildButterfly` | តួ + ស្លាប 2 (Cylinder) លាតរាល់ 0.05 វិនាទី | **6** | ស្លាបជាថាស, CFrame រាល់ frame |
| I5 | Weather → Lighting tween | `applyLightingAtmosphere` | Tween ClockTime/Brightness/Ambient/Fog តាម Weather Machine | **6.5** | ល្អ តែប្រកួតជាមួយ A12 |
| I6 | **សំឡេង** | `ClientAudio.luau` | ស្ទើរតែទាំងអស់ `rbxassetid://0` (ស្ងាត់), មានតែ water | **1** | ហ្គេមស្ងាត់ស្មើនឹង 90% → បាត់អារម្មណ៍ "cozy" |
| I7 | Trail/sparkle លើឧបករណ៍ | `ToolManager` → `addTierAura`, `addToolTrail` | Trail + particles តាម tier | **6.5** | ល្អ តែភ្លឺខ្លាំងនៅ tier ខ្ពស់ |

### J. Store art (icon / thumbnail)

| # | របស់ | ឯកសារ | រូបរាងបច្ចុប្បន្ន | ពិន្ទុ | ចំណុចខ្សោយធំបំផុត |
|---|---|---|---|---|---|
| J1 | Game icon 512 | `assets/roblox-game-icon-512.png` | រូបភាព AI concept | **5** | មិនដូចហ្គេមពិត (ហ្គេមជា Part) → អ្នកលេងខកចិត្ត |
| J2 | Thumbnail 16:9 | `assets/roblox-thumbnail-16x9.png` | រូបភាព AI concept | **5** | ដូច J1 |
| J3 | Poster + gameplay PNG | `assets/Co-Op-*-poster/gameplay.png` | រូបភាព AI | **5** | ត្រូវពិនិត្យ license និងភាពស៊ីសង្វាក់នឹងរូបក្នុងហ្គេម |
| J4 | Preview JPG 4 | `assets/preview-*.jpg` | រូបភាព AI | **5** | ដូច J1 |

### K. Preview WebGL (មិនមែន Roblox — ធ្វើក្រោយ)

| # | របស់ | ឯកសារ | ចំណាំ |
|---|---|---|---|
| K1 | ពិភព Three.js | `src/game/world3d.ts` (2,283 បន្ទាត់), `worldMaterials.ts` (609) | មាន canvas texture (grass/wood/stone/cliff/marble), Sanctuary Monument, juicer gear, instanced particles — **គំរូល្អ** សម្រាប់ art direction ប៉ុន្តែមិនអាចយកមក Roblox ដោយផ្ទាល់ |

---

## 4. របស់ដែលខ្វះ (GAPS) — VERIFIED

| ខ្វះ | ស្ថានភាព |
|---|---|
| Sanctuary monument | **មិនមាន** ក្នុង `roblox-repo/` (grep រកឃើញតែឈ្មោះក្នុង `GameConfig` និង `MainHUD`) |
| សំឡេង / តន្ត្រី | SoundId ស្ទើរតែទាំងអស់ = `rbxassetid://0` |
| MeshPart / Texture / SurfaceAppearance / MaterialVariant | **0 កន្លែង** (grep ទាំង `roblox-repo/src`) |
| Animation (Animator/LoadAnimation) | **0 កន្លែង**; pet/boss ផ្លាស់ដោយ CFrame |
| StreamingEnabled | **មិនបានសរសេរក្នុង** `SkyGreenhouse.rbxlx` (Workspace មានតែ Name + CurrentCamera) → ស្ទើរតែប្រាកដថា **បិទ** (ត្រូវពិនិត្យក្នុង Studio) |
| ជញ្ជាំងផ្ទះកញ្ចក់ | គ្មាន (ដំបូលមាន ជញ្ជាំងអត់) |
| Terrain (ដីពិត) | គ្មាន; ប្រើ Part ទាំងអស់ |
| Texture មេឃ | Sky ទទេ |

---

## 5. បញ្ហាធំៗ 10 (TOP 10 PROBLEMS)

| # | បញ្ហា | ហេតុអ្វីសំខាន់ | ភស្តុតាង |
|---|---|---|---|
| 1 | **Silhouette ខ្សោយ** — កោះជាបន្ទះសំប៉ែត គ្មានជ្រុងថ្ម | អ្នកលេងឃើញហ្គេមដំបូងពី thumbnail/ចម្ងាយ → ត្រូវអានបានភ្លាម | A1, G2, G6 |
| 2 | **គ្មាន texture/material ពិសេស** — Part ពណ៌តែមួយ | "flat single-color blocks" = បំពាន quality bar | grep = 0 MeshPart/Texture |
| 3 | **Lighting ប្រកួតគ្នា 3 កន្លែង** | រូបភាពប្រែប្រួលតាម script ណារត់ចុងក្រោយ | build-rbxlx.js, FarmManager, WeatherVisuals |
| 4 | **សំឡេងស្ងាត់** | អារម្មណ៍ "cozy premium" បាត់ 50% | `ClientAudio.luau` |
| 5 | **ភ្លៀងប្រើ Part ~1,000 + tween** | ហានិភ័យ FPS លើទូរស័ព្ទមធ្យម (SEA) | `WeatherVisuals.startRain/spawnDroplet` |
| 6 | **Sanctuary monument គ្មាន** | ជាតម្រូវការក្នុង brief និងជាចំណុចចងចាំរបស់ហ្គេម | grep |
| 7 | **ការចម្លងដដែលៗ** — កោះ 8, ពិភព 3, station 6 ដូចគ្នា | ហ្គេមមើលទៅ "generated" មិនមែន "crafted" | G2, G3, G5, G6 |
| 8 | **ផ្ទះកញ្ចក់គ្មានជញ្ជាំង/glazing bar** | Hero build មិនអានថាជា conservatory | B1, B2 |
| 9 | **HUD ប្រើ emoji ជា icon + ច្រើនជួរពេកលើអេក្រង់តូច** | ខុសគ្នាតាម device, អានយ៉ាក | H1, H4, H7 |
| 10 | **គ្មាន StreamingEnabled + គ្មាន LOD/culling** និង pet/boss គ្មាន animation | Part ទាំងអស់ render ព្រមគ្នា; ចលនាមិន smooth | rbxlx, PetManager, BossManager |

---

## 6. លំដាប់អាទិភាព និងលំដាប់ដែលខ្ញុំស្នើ

### 6.1 លំដាប់អាទិភាព (ខ្ពស់ → ទាប) តាម "ផលប៉ះពាល់ ÷ ការងារ"

| លំដាប់ | របស់ | ហេតុផល |
|---|---|---|
| P1 | Conservatory (B1–B4) | Hero build, អ្នកលេងឃើញរាល់វិនាទី |
| P2 | ដីកោះ + ជ្រុង + underside (A1, A2, A11) | Silhouette = 50% នៃការយល់ឃើញពីចម្ងាយ |
| P3 | Planter + ដំណាំ (C1–C6) | Core loop, ឃើញញឹកញាប់បំផុត |
| P4 | Lighting foundation (A12, A13) | ប៉ះពាល់ **គ្រប់** រូបភាព; ធ្វើមុន = សន្សំពេលក្រោយ |
| P5 | Sanctuary monument (G7) | ខ្វះទាំងស្រុង, ជាតម្រូវការ brief |
| P6 | Sky Juicer + Delivery Cart (D1, D2) | ជាម៉ាស៊ីនសំខាន់, កែរហ័ស |
| P7 | Pets/dragons (G1) — visual only | ត្រូវការ Phase 2 ដាច់ដោយឡែក |
| P8 | HUD/modals (H1–H7) | ប៉ះពាល់ការយល់ដឹង, តែមិនបន្ទាន់ជាងពិភព |
| P9 | Weather VFX + audio (I1–I6) | audio = ផលប៉ះពាល់ខ្ពស់/ការងារតិច (លើកលើស I1 ភ្លៀង) |
| P10 | Icon/thumbnails (J1–J4) | សំខាន់ពេល publish ចុងក្រោយ |

### 6.2 លំដាប់ដែលខ្ញុំស្នើ (សម្រាប់ Phase 1)

ប្រៀបធៀបនឹងលំដាប់ default របស់អ្នក ខ្ញុំស្នើ **2 ការផ្លាស់ប្តូរ** (សុំការអនុញ្ញាត)៖

```
STEP 0   Palette + Material lock   (30–60 នាទី, គ្មានការផ្លាស់ប្តូរ gameplay)  ← ថ្មី
STEP 1   Conservatory / Greenhouse (hero)                    = default #1
STEP 2   Planters + crop growth stages                       = default #2
STEP 3   Sky island: ground, cliff, edge, underside           = default #3
STEP 3.5 Lighting foundation (day/night/weather)              ← ផ្លាស់ពី #8 មកមុន
STEP 4   Sanctuary monument  (ត្រូវសាងសង់ថ្មីទាំងស្រុង)      = default #4
STEP 5   Sky Juicer + Delivery Cart                           = default #5
STEP 6   Pets / dragons (visual only)                         = default #6
STEP 7   HUD, modals, tooltips, notifications                 = default #7
STEP 8   Weather VFX + audio mood (ភ្លៀងត្រូវសរសេរឡើងវិញ)     = default #8 (នៅសល់)
STEP 9   Game icon + thumbnails                               = default #9
```

**ហេតុផលផ្លាស់ STEP 3.5 មកមុន:** បើ Lighting មិននឹងនៅ រាល់រូបភាព BEFORE/AFTER ខាងមុខនឹងប្រែប្រួល ហើយយើងត្រូវធ្វើម្តងទៀត។ ការងារតូច (កែកន្លែងតែមួយ) តែផលប៉ះពាល់ធំ។

### 6.3 Performance budget — គោលការណ៍ដែលខ្ញុំនឹងប្រើគ្រប់ item

| ប្រភេទ | ដែនកំណត់សំណើ |
|---|---|
| Part ឋិតិវន្ត ក្នុងតំបន់មួយ | ≤ 400 Part ក្នុងតំបន់ដែលឃើញព្រមគ្នា |
| Part ឋិតិវន្ត ទូទាំងហ្គេម (មិនរាប់ villa/pets) | ≤ 1,800 Part |
| PointLight ដែលបើកព្រមគ្នា | ≤ 8 (Shadows = false ទាំងអស់) |
| ParticleEmitter សកម្ម | ≤ 12 ព្រមគ្នា |
| Part សម្រាប់ VFX មួយវិនាទី | ≤ 40 (បើលើស → ប្តូរទៅ ParticleEmitter) |
| Pet ១ ដួង | ≤ 60 Part, CastShadow = false |
| MeshPart (បើប្រើ) | ≤ 3k triangles / ដុំ, ត្រូវពិនិត្យ license |

---

## 7. សំណើ Palette (រង់ចាំការអនុម័តក្នុង STEP 0)

បច្ចុប្បន្ន `GameConfig.Visual` មានពណ៌រួចហើយ (grass 78,168,93 · wood 142,92,52 · gold 214,168,78 · slate/stone · cream 250,248,243)។
ខ្ញុំស្នើ **រក្សាតម្លៃដើមទាំងនេះ** (ដើម្បីកុំខូចអ្វី) ហើយបន្ថែមតែ **token ថ្មី 6** សម្រាប់ជម្រៅ និងពន្លឺ៖

| Token | តម្លៃសំណើ | ប្រើសម្រាប់ |
|---|---|---|
| `slate.900` | 26,32,34 | ស្រមោលជ្រៅ, ជញ្ជាំងខាងក្នុង |
| `slate.700` | 41,54,46 (រួចមាន = metalDark) | ដែក, ស៊ុម |
| `forest.600` | 44,114,62 (រួចមាន = leafDark) | ស្លឹកជ្រៅ, moss |
| `berry.500` | 156,76,99 (រួចមាន = blush) | ក្រណាត់, awning |
| `ivory.100` | 250,248,243 (រួចមាន = cream) | ស៊ុមស, ថ្មម៉ាប |
| `brass.400` | 214,168,78 (រួចមាន = gold) | ដែកសំរិទ្ធ |
| `moss` (ថ្មី) | 74,92,58 | ស្នាមបៃតងលើថ្ម/ឈើ |
| `dew` (ថ្មី) | 206,232,240 | ផ្ទៃសើម, កញ្ចក់ខាងក្នុង |

**មិនប៉ះ** monetization, មិនប៉ះ gameplay ណាមួយ។

---

## 8. Test checklist ខ្លីៗ (សម្រាប់អ្នកសាកល្បងខ្លួនឯង — ខ្ញុំមិនអាចរត់ Studio)

1. បើក `roblox-repo` ក្នុង Studio តាម `default.project.json` (Rojo connect) ឬបើក `SkyGreenhouse.rbxlx`។
2. **F5** រង់ចាំ 4–5 វិនាទី → មើល Output: តើមាន `warn` ពី `FarmManager/WorldManager` ទេ?
3. ឈរនៅ `SpawnLocation` (lobby Z≈-92) → មើលជុំវិញ។ បន្ទាប់មកដើរឆ្លងស្ពានទៅកោះ (Z≈-70)។
4. ឡើងទៅជិតផ្ទះកញ្ចក់ (Z≈-24) → មើលដំបូលពីចម្ងាយ 30 studs, 10 studs, 3 studs។
5. **Lighting** → ពិនិត្យថា `StreamingEnabled` បើក/បិទ, `Technology` = Future? (build script ដាក់ 2)
6. សាកដាំដំណាំ 1 plot → មើល 3 ដំណាក់កាល និង VFX។
7. Shift+F5 → View → Performance Stats → មើល Parts/Draw calls **មុន** និង **ពេលភ្លៀង**។
8. Mobile emulator (Device: iPhone SE / low-end Android) → សាកមើល HUD និង FPS។

---

## 9. សេចក្តីសន្និដ្ឋាន

ហ្គេមនេះ **មានរចនាសម្ព័ន្ធ code ល្អ និង feature ច្រើន** តែរូបរាងនៅកម្រិត **"prototype ស្អាត"** មិនទាន់ "premium"។
ហ្គេមនេះ **មានរចនាសម្ព័ន្ធ code ល្អ និង feature ច្រើន** តែរូបរាងនៅកម្រិត **"prototype ស្អាត"** មិនទាន់ "premium"។
ទាំង 3 អាចកែបាន **ដោយមិនប៉ះ gameplay** និង **ដោយមិនបំពាន performance** បើធ្វើតាមលំដាប់ខាងលើ។
