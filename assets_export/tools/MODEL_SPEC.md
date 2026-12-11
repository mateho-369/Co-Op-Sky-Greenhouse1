# 3D Tool Kit — Celestial Sky Blade (`Tool_CelestialBlade.glb`)

## Files Included
- **`Tool_CelestialBlade.glb`** *(Recommended — Roblox Studio-ready binary `glTF 2.0`)* — `9,766` triangles, `14,214` vertices, `42` named nodes (`Blade`, `Winged_Guard`, `Grip`, `Pommel`), `10` PBR materials + embedded `Celestial_Runes` texture.
  - Pre-configured **`Handle`** node at `Grip_Core` so `ToolManager.server.luau` automatically grips the sword at the navy leather handle (`Grip`) instead of the blade!
  - Upright `+Y` tip (`5.67` studs tall), Pommel base at `Y = 0`, centered `X = 0, Z = 0`, flat blade facing `±Z`.
- **`Celestial_Sky_Blade_Raw.glb`** — Raw binary GLB exported directly from the Celestial Sky Blade 3D generator.
- **`Celestial_Sky_Blade_Preview.png`** — Dual-angle (front & 3/4) inspection render.

## Quick Import in Roblox Studio
1. Open `roblox-repo/SkyGreenhouse.rbxlx` in Roblox Studio.
2. In Studio **Avatar / Model → Import 3D**, pick **`Tool_CelestialBlade.glb`**.
3. Confirm it imports cleanly (`Handle` inside the grip, plus `Blade`, `Winged_Guard`, `Pommel`).
4. Rename the imported `Model` to **`Tool_CelestialBlade`** and drag it into **`ReplicatedStorage/CustomAssets`**.
5. Press **Play (F5)** — `ToolManager` + `AssetLoader` equips `Tool_CelestialBlade` automatically!
6. *(Optional for publishing)* Right-click `Tool_CelestialBlade` → **Save to Roblox** as a Model and paste its ID into `AssetIds.luau` under `AssetIds.Tools.CelestialBlade`.
