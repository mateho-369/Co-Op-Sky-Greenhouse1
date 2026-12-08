# Publish Guide — Co-Op Sky Greenhouse (Sky Worlds RPG)

This project is **100% PC & Roblox Studio ready** (`Rojo` + pre-built `SkyGreenhouse.rbxlx` Place file), with DataStore persistence, native `leaderstats`, Growtopia-inspired World Door & Permanent Weather Machines, Mining & Blacksmith Crafting, Boss Citadel raids, Lv.50 3D Pets, Expandable Tier-10 Sky Lands, 7-Chapter Storyline, VIP & Robux Store, Daily Streak & Playtime Gifts, and Official Group +15% Coin perks.

---

## 1. Open in Roblox Studio on Your PC (1-Click or Rojo)

### Option A — Instant Open (Zero Extra Installs)
1. Double-click **`SkyGreenhouse.rbxlx`** directly inside `roblox-repo/` (or double-click **`BUILD_ROBLOX_PLACE.bat`** on Windows / run `./build-studio.sh` on Mac/Linux).
2. Roblox Studio opens with `Workspace`, `Lighting`, `ReplicatedStorage`, `ServerScriptService`, and `StarterPlayerScripts` already loaded.
3. Press **Play (F5)** to playtest immediately!

### Option B — Live Rojo Sync (Recommended While Editing)
1. Install [Rojo](https://rojo.space/) (v7.4+) and the **Rojo Studio Plugin**.
2. Inside `roblox-repo/`, double-click **`RUN_ROJO_SERVE.bat`** or run:
   ```bash
   rojo serve default.project.json
   ```
   *(Or build a `.rbxlx` anytime with `rojo build default.project.json -o SkyGreenhouse.rbxlx`.)*
3. In Roblox Studio open **Plugins → Rojo → Connect**.

---

## 2. Enable API Services & Experience Settings
1. **Home → Game Settings → Security** → Turn **ON** **Enable Studio Access to API Services** (saves Coins, Gems, 25-tier Tools, Ascensions, Crops, Ores, Relics, Pets, Weather Machines, Daily Streak, Lands, and Storyline).
2. **Home → Game Settings → Avatar** → Set to **R15** (best animation & engagement compatibility).

---

## 3. Existing Concept Icon & 16:9 Thumbnail — Review Before Upload
Local candidate PNGs are available in `roblox-repo/assets/`:
- **Concept game icon (512×512 PNG):** `assets/roblox-game-icon-512.png`
- **Concept game thumbnail (1920×1080 16:9 PNG):** `assets/roblox-thumbnail-16x9.png`

These are concept illustrations, not verified screenshots from the current Roblox Studio build. Their source/publication rights and runtime fidelity are not verified. A download link does not mean they are approved for publication. Before uploading under **Creator Dashboard → Your Experience → Places / Overview → Icon & Thumbnails**, test the current build in Studio, verify rights and current Dashboard requirements, and obtain the owner's explicit approval.

---

## 4. Creator Hub Monetization IDs & Smart Tiered Pricing

Paste all created IDs into **`monetization.config.json`** and run:
```bash
npm run apply-ids
```
*(Or paste directly into `src/ReplicatedStorage/Config/GameConfig.luau`.)* Running `npm run apply-ids` automatically updates `GameConfig.luau`, verifies every `.luau` file, and rebuilds `SkyGreenhouse.rbxlx`.

### GamePasses (`GameConfig.Monetization.passes`)
| Key | Display Name | Recommended Tier |
| :--- | :--- | :--- |
| `AutoWaterCan` | 💧 Auto-Water Can | **149 R$** |
| `MegaHarvestBasket` | 🧺 Mega Harvest Basket (2x AoE + 25% Coins) | **249 R$** |
| `AutoCollectMagnet` | 🧲 Magnet Harvest Aura (Auto-Collect Crates) | **299 R$** |
| `VIPGoldenCart` | 🛒 VIP Golden Cart (2x Team Payout) | **349 R$** |
| `ExtraPlotSlot` | 🌱 +1 Sky Plot Slot | **399 R$** |
| `VIPSkyCrown` | 👑 VIP Celestial Crown (+50% All & 2x Daily) **[BEST VALUE]** | **699 R$** |

### Developer Products (`GameConfig.Monetization.products`)
| Key | Display Name | Recommended Tier |
| :--- | :--- | :--- |
| `TriggerRainbowRain` | 🌈 Server 3x Rainbow Rain | **49 R$** *(Impulse)* |
| `GemPouchSmall` | 💎 Emerald Gem Pouch (+120 Gems) | **69 R$** *(Impulse)* |
| `StarterBundle` | 🚀 Pro Sky Starter Pack **[STARTER DEAL]** | **79 R$** *(Impulse)* |
| `StarterCoinPack` | 🪙 Royal Coin Chest (+5,000 Coins) | **99 R$** |
| `TriggerStarfallEvent` | 🌠 Server Starfall Storm | **149 R$** |
| `ServerPartyBoost` | 🎉 Server 2x Party Boost (15m All Players) | **199 R$** |
| `GemVaultLarge` | 👑 Royal Gem Vault (+550 Gems) **[BEST VALUE]** | **299 R$** |

### Roblox Group Bonus (`GameConfig.Group`)
- Create a **Roblox Group**, attach the experience under that Group in Roblox Studio, and set `"groupId": YOUR_GROUP_ID` in `monetization.config.json`.
- Group Members automatically receive **+15% All Coins forever** plus a **+500 Coins & +15 Gems** welcome gift on join!
- Share new promo codes (`SKYLAUNCH`, `GROWTOPIA`, `DRAGONS`, `PRO2026`, plus future codes you add in `GameConfig.PromoCodes`) in your Group Shout on every game update.

---

## 5. Custom 3D Mesh Kits (`assets_export/`) — របៀបដាក់ម៉ូដែល 3D ចូល Roblox Studio

The workspace already includes ready-to-import Studio 3D `.obj` + `.mtl` kits in `assets_export/`:

| Kit Folder | Model File | `CustomAssets` Name | `AssetIds.luau` Slot |
| :--- | :--- | :--- | :--- |
| `assets_export/greenhouse/` | `Conservatory_Frame.obj` + `Conservatory_Glazing.obj` | `Conservatory` | `AssetIds.Conservatory.Model` |
| `assets_export/dragon/` | `Pet_dragon_Studio_Ready.glb` (ឬ `Crimson_Sky_Dragon.obj`) | `Pet_dragon` | `AssetIds.Pets.dragon` |
| `assets_export/phoenix/` | `Pet_phoenix_Studio_Ready.glb` | `Pet_phoenix` | `AssetIds.Pets.phoenix` |
| `assets_export/tools/` | `Golden_Watering_Can.obj` | `Tool_WateringCan` | `AssetIds.Tools.WateringCan` |
| `assets_export/tools/` | `Crystal_Sky_Pickaxe.obj` | `Tool_SkyPickaxe` | `AssetIds.Tools.CrystalPickaxe` |
| `assets_export/tools/` | `Celestial_Sky_Blade.obj` | `Tool_CelestialBlade` | `AssetIds.Tools.CelestialBlade` |

### ជំហានងាយៗក្នុង Roblox Studio (តេស្តភ្លាមៗមិនចាំបាច់ Upload)
1. បើក `roblox-repo/SkyGreenhouse.rbxlx` ក្នុង Roblox Studio ។
2. នៅក្រោម **`ReplicatedStorage`** សូមបង្កើត `Folder` ថ្មីឈ្មោះ **`CustomAssets`** ។
3. ចុច **Avatar / Model → Import 3D** ហើយជ្រើសរើសឯកសារ `.glb` ឬ `.obj` (ឬពន្លា `.zip`) ពីថត `assets_export/` ។ (សម្រាប់នាគ `.glb` សូមកំណត់ `WingMembranes.DoubleSided = true`) ។
4. ប្តូរឈ្មោះ Model ដែល Import រួចទៅតាមតារាងខាងលើ (ឧ. **`Pet_dragon`**, **`Tool_WateringCan`**, **`Tool_CelestialBlade`**) រួចអូសដាក់ចូលក្នុង **`ReplicatedStorage/CustomAssets`** ។
5. ចុច **Play (F5)** — `AssetLoader.luau` នឹងផ្ទុកម៉ូដែល 3D របស់អ្នកដោយស្វ័យប្រវត្តិ (បើមិនទាន់ដាក់ ហ្គេមនៅតែដំណើរការជាមួយម៉ូដែល Procedural ដើម) ។

---

## 6. Free Creator Store Audio (`AssetIds.Audio`) — របៀបដាក់សំឡេង Free

All sound slots in `src/ReplicatedStorage/Config/AssetIds.luau` support instant free **Roblox Creator Store** audio IDs (`Toolbox → Audio`):
- `plant` — soft soil dig / leaf pop (`plant`, `dirt`, `pop`)
- `water` — water splash (`splash`, `water drop`)
- `harvest` / `coin` — crisp chime (`coin`, `sparkle`, `chime`)
- `combo` — rising ding / hit (`sword slash`, `combo hit`)
- `purchase` / `cashout` — cash register / chest fanfare (`level up`, `cash register`, `fanfare`)
- `error` — gentle deny buzz (`ui error`)
- `weather` — magic wind / shimmer (`magic chime`)
- `music_menu` / `music_world` — relaxing cozy acoustic / sky fantasy loop (`cozy`, `peaceful adventure`)

ចុច Right-click លើសំឡេង Free ណាមួយក្នុង **Toolbox → Audio → Copy Asset ID** រួចបិទភ្ជាប់លេខ ID ចូលក្នុង `AssetIds.luau` (`AssetIds.Audio`) ជាការស្រេច!

