# 3D Pet Kit — Solar Phoenix (`Pet_phoenix_Studio_Ready.glb`)

## Files Included
- **`Pet_phoenix_Studio_Ready.glb`** — multi-node PBR binary `glTF 2.0` (`3,396` triangles, `11` separated parts: `Torso`, `Neck`, `Head`, `Beak`, `CrestPlumes`, `Eyes`, `WingBones`, `WingFeathersPrimary`, `WingFeathersFlame`, `TailPlumes`, `Talons`), facing `-Z` natively for Roblox `PetManager`.
- **`Solar_Phoenix_GLB_Preview.png`** — dual-angle (3/4 front + side profile) offline inspection render.

## Quick Import in Roblox Studio
1. Open `roblox-repo/SkyGreenhouse.rbxlx` in Roblox Studio.
2. In Studio **Avatar / Model → Import 3D**, pick **`Pet_phoenix_Studio_Ready.glb`**.
3. Rename the imported `Model` to **`Pet_phoenix`** and drag it into **`ReplicatedStorage/CustomAssets`**.
4. Select `WingFeathersFlame` inside `Pet_phoenix` and confirm **`DoubleSided = true`** so the translucent solar wing membrane renders crisply from every angle.
5. Press **Play (F5)** — `PetManager` + `AssetLoader` automatically loads `Pet_phoenix`!
6. *(Optional for publishing)* Right-click `Pet_phoenix` → **Save to Roblox** as a Model and paste its ID into `AssetIds.luau` under `AssetIds.Pets.phoenix`.
