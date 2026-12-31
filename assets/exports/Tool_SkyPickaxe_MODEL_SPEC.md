# Tool_SkyPickaxe — Model Spec (Item #4)

Procedural `bpy` pickaxe built from the approved reference art
(`src/assets/images/regen_crystal_pickaxe_1796800579134.jpg`): dark wood
shaft, leather spiral wrap, brass pommel, silver X-strap collar, twin
faceted crystal blades, top crystal spike, glow crest gems + blade tips.

- **Generator:** `assets/blender_scripts/sky_pickaxe/build_sky_pickaxe.py`
- **Exports:** `assets/exports/Tool_SkyPickaxe.glb` (Signature Crystal base)
  + `_T1_Wood`, `_T7_Gold`, `_T21_Celestial`, `_T25_Omega` variants
- **Preview:** `assets/previews/sky_pickaxe_preview.html`
  (Headless check renders: `assets/previews/sky_pickaxe_blender_*.png`)

## Geometry

- 1,260 triangles, 7 named parts under root `Tool_SkyPickaxe`
- Size ≈ 3.73 (X) × 4.04 (Y) × 0.61 (Z) studs in glTF space; Y-up,
  pommel grounded at Y=0, blades span X (reference display pose)
- Grip pivot (preview): Y ≈ 1.35, middle of the leather wrap

| Part | Material | Notes |
|---|---|---|
| `Handle` | ShaftWood | Tapered shaft; **grip node** targeted by `ToolManager` |
| `LeatherWrap` | Leather | Spiral tube wrap around lower shaft |
| `Pommel` | Trim (brass) | Merged spike + collar + ring |
| `HeadCollar` | Accent | Barrel, skirt, top ring, X straps front/back |
| `CrystalBlades` | Primary | Twin diamond-ridge faceted blades + top spike (merged) |
| `CrestGem` | Glow | Front/back gems seated proud of the X crossing |
| `BladeTips` | Glow | Small glow cones capping each blade tip (merged) |

## Materials / tiers

One clean base mesh. Variants swap **Primary** (blades/spike),
**Accent** (collar metal) and **Glow** (gems/tips) per `RANK_STYLES` in
`ToolManager.server.luau`. `ShaftWood`, `Leather` and brass `Trim` are
constant across tiers.

| Style | Primary (blades) | Accent (collar) | Glow (gems) | Rough/Metal (Primary) |
|---|---|---|---|---|
| Signature Crystal (base) | (38,182,214) cyan crystal, slight emission | (176,186,198) silver | (96,224,248) | 0.32 / 0.05 |
| T1 Wood | (134,92,54) | (178,128,76) wood | (120,210,255) | 0.70 / 0.05 |
| T7 Gold | (232,184,58) | (255,228,128) | (255,216,92) | 0.28 / 0.95 |
| T21 Celestial | (228,206,128) | (148,238,255) | (168,246,255) | 0.25 / 0.90 |
| T25 Omega | (255,214,88) | (255,252,238) | (128,252,255) | 0.18 / 1.00 |

## Roblox wiring

1. Studio → **Import 3D** → `assets/exports/Tool_SkyPickaxe.glb`
2. Rename the Model to `Tool_SkyPickaxe`
3. Drag into `ReplicatedStorage/CustomAssets`
4. Play — auto-equips via
   `AssetLoader.TrySpawnModel("Tool_SkyPickaxe", AssetIds.Tools.CrystalPickaxe)`
   in `ToolManager.buildSkyPickaxe`; the `Handle` shaft node is the grip target.

**Orientation note:** the blades span X in the model (front display pose
matching the reference art). The procedural Luau fallback strikes forward
(blades along Z). If you prefer that in-hand pose, yaw the pickaxe Grip
CFrame ~90° in `ToolManager.buildSkyPickaxe` — the `Handle` grip node
works either way. At ~4 studs tall it is a chunky two-handed-style tool;
scale the root in Studio if you want it smaller in-hand.
