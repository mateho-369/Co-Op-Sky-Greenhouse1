# 3D Raid Boss Kit — Elder Crystal Golem (`Boss_crystal_golem.glb`)

## Files Included
- **`Boss_crystal_golem.glb`** *(Recommended — Roblox Studio-ready binary `glTF 2.0`)* — `5,030` triangles, `10,168` vertices, `35` separated articulated armor & crystal parts (`Torso`, `Head`, `HelmGuard`, `Visor`, `Core`, `Pauldron_L/R`, `CrystalCluster_L/R`, `HammerHandle`, `HammerHead`, limbs), `5` PBR materials (`Basalt`, `BasaltDark`, `Crystal`, `CrystalCore`, `Visor` with cyan emissive).
  - Pre-scaled `4.0×` for Roblox Boss Arena scale (`9.80 × 13.79 × 6.33` studs), grounded at `Y = 0`, centered `X = 0, Z = 0`, front & warhammer facing **`-Z`**.
  - Includes node named **`Torso`** matching `BossManager.server.luau` collision setup.
- **`Elder_Crystal_Golem_Raw.glb`** — Exact unmodified binary GLB copy from DesignArena (`model (1).glb.txt` renamed cleanly).
- **`Boss_crystal_golem_Preview.png`** — 3-angle (3/4 front `-Z`, direct front `-Z`, side `+X`) inspection render.

## Quick Import in Roblox Studio
1. Open `roblox-repo/SkyGreenhouse.rbxlx` in Roblox Studio.
2. In Studio **Avatar / Model → Import 3D**, pick **`Boss_crystal_golem.glb`**.
3. Rename the imported `Model` to **`Boss_crystal_golem`** and drag it into **`ReplicatedStorage/CustomAssets`**.
4. Press **Play (F5)** — `BossManager` + `AssetLoader` spawns `Boss_crystal_golem` at East Citadel!
5. *(Optional for publishing)* Right-click `Boss_crystal_golem` → **Save to Roblox** as a Model and paste its ID into `AssetIds.luau` under `AssetIds.Bosses.crystal_golem`.
