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
