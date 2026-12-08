# 3D Pet Kit — Crimson Sky Dragon

## Files Included
- **`Pet_dragon_Studio_Ready.glb`** *(Recommended — your selected DesignArena GLB, pre-rotated 180° to face `-Z` for Roblox `PetManager`)* — `6,852` triangles, `12` separated parts (`Legs`, `Torso`, `Neck`, `Head`, `Jaw`, `Horns`, `Eyes`, `WingBones`, `WingMembranes`, `Tail`, `Spade`, `Spikes`), `6` PBR materials.
- **`Selected_Crimson_Dragon.glb`** — exact copy of your selected `public/assets/aistudio/model.glb` (raw Blender export facing `+Z`).
- **`Selected_Dragon_GLB_Preview.png`** — dual-angle (3/4 front + side profile) offline inspection render of your `.glb`.
- **`Crimson_Sky_Dragon.obj` + `Crimson_Sky_Dragon.mtl` + `Crimson_Dragon_Studio_Import_Kit.zip`** — alternate backup `.obj` kit (`3,510` triangles, `-Z` forward).

## Quick Import in Roblox Studio (No Upload ID Wait Required)
1. Open `roblox-repo/SkyGreenhouse.rbxlx` in Roblox Studio.
2. In Studio **Avatar / Model → Import 3D**, pick **`Pet_dragon_Studio_Ready.glb`**.
3. Confirm it imports cleanly into Workspace, check **`WingMembranes`** → set **`DoubleSided = true`** in Properties so translucent wing membranes render cleanly from below.
4. Rename the imported `Model` to **`Pet_dragon`**.
5. Inside **`ReplicatedStorage`**, create (or open) Folder **`CustomAssets`** and drag **`Pet_dragon`** inside it (`ReplicatedStorage.CustomAssets.Pet_dragon`).
6. Press **Play** — `PetManager` + `AssetLoader` automatically loads your custom 3D dragon!
7. *(Optional for publishing)* Right-click `Pet_dragon` → **Save to Roblox** as a Model and paste its Asset ID into `roblox-repo/src/ReplicatedStorage/Config/AssetIds.luau` under `AssetIds.Pets.dragon`.
