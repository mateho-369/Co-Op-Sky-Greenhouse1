# 3D Pet Kit — Aether Void Wyrm (`Pet_void_dragon_Studio_Ready.glb`)

## Files Included
- **`Pet_void_dragon_Studio_Ready.glb`** — Studio-ready binary `glTF 2.0` (`3,316` triangles, `2,884` vertices, `10` separated parts: `Torso`, `Neck`, `Head`, `Jaw`, `Horns`, `Eyes`, `WingBones`, `WingMembranes`, `Tail`, `Spikes`) with **embedded PBR textures** (`obsidian_basecolor`, `membrane_basecolor`). Automatically corrected from raw export (`+90°` X-axis pitch, `1.5×` scale, bottom `Y = 0`, Z-centered) so it flies horizontally facing **`-Z`** for Roblox `PetManager` (`~3.57 × 1.14 × 3.25` studs).
- **`Aether_Void_Wyrm_Raw.glb`** — Exact unmodified copy of `public/assets/aistudio/void_dragon.glb` (renamed from `model.glb (2).txt`).
- **`Void_Wyrm_GLB_Preview.png`** — 3-angle (3/4 front, direct front `-Z`, side `+X`) offline inspection render of the Studio-ready orientation.

## Quick Import in Roblox Studio
1. Open `roblox-repo/SkyGreenhouse.rbxlx` in Roblox Studio.
2. In Studio **Avatar / Model → Import 3D**, pick **`Pet_void_dragon_Studio_Ready.glb`** (do NOT import the raw file directly unless you rotate it manually).
3. Rename the imported `Model` to **`Pet_void_dragon`** and drag it into **`ReplicatedStorage/CustomAssets`**.
4. Select `WingMembranes` inside `Pet_void_dragon` and confirm **`DoubleSided = true`** so the translucent purple void wing membranes render cleanly from every camera angle.
5. Press **Play (F5)** — `PetManager` + `AssetLoader` automatically loads `Pet_void_dragon`!
6. *(Optional for publishing)* Right-click `Pet_void_dragon` → **Save to Roblox** as a Model and paste its ID into `AssetIds.luau` under `AssetIds.Pets.void_dragon`.
