# 3D Pet Kit — Night Drake (`Pet_drake.glb`)

## Files Included
- **`Pet_drake.glb`** *(Recommended — Roblox Studio-ready binary `glTF 2.0`)* — `5,760` triangles, `6,159` vertices, `12` separated parts (`Head`, `Crown_Horns`, `Torso`, `Belly_Plates`, `Foreleg_L/R`, `Hindleg_L/R`, `Wing_L/R`, `Tail`, `Tail_Spade`), `5` PBR materials + `6` embedded PNG textures.
  - Pre-rotated `180°` around Y so the snout faces **`-Z`** for Roblox `PetManager`, scaled `1.2×` (`3.35 × 1.85 × 2.14` studs), grounded at `Y = 0`, centered `X = 0, Z = 0`.
- **`Night_Drake_Raw.glb`** — Exact unmodified binary GLB copy from DesignArena (`pet_night_drake.glb_219b09d5.txt` renamed cleanly, facing `+Z`).
- **`Pet_drake_Preview.png`** — 3-angle (3/4 front `-Z`, direct front `-Z`, side `+X`) inspection render.

## Quick Import in Roblox Studio
1. Open `roblox-repo/SkyGreenhouse.rbxlx` in Roblox Studio.
2. In Studio **Avatar / Model → Import 3D**, pick **`Pet_drake.glb`**.
3. Select `Wing_L` and `Wing_R` in `Pet_drake` and ensure **`DoubleSided = true`** if wing membranes appear thin from below.
4. Rename the imported `Model` to **`Pet_drake`** and drag it into **`ReplicatedStorage/CustomAssets`**.
5. Press **Play (F5)** — `PetManager` + `AssetLoader` spawns your custom Night Drake!
6. *(Optional for publishing)* Right-click `Pet_drake` → **Save to Roblox** as a Model and paste its ID into `AssetIds.luau` under `AssetIds.Pets.drake`.
