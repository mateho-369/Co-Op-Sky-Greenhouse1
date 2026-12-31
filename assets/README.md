# Assets — Blender → Roblox pipeline

Procedural 3D production for Co-Op Sky Greenhouse. Workflow (human-in-the-loop,
one item at a time): write a `bpy` generator → run Blender headless → export **GLB** →
generate an interactive Three.js preview → review → commit.

## Folders

| Folder | Contents |
|---|---|
| `blender_scripts/<item>/` | `bpy` generator scripts (`build_<item>.py`), per-item notes/specs |
| `exports/` | Exported `.glb` files, named for `ReplicatedStorage/CustomAssets` (e.g. `Tool_WateringCan.glb`) |
| `previews/` | Interactive HTML/Three.js previews (+ Blender inspection renders) |

## Headless Blender — Step 2 status (verified 2026-12-30)

- This sandbox cannot reach the Debian mirrors, so `apt-get install blender` fails here.
  **Equivalent used:** official PyPI `bpy` module (Blender as a Python module) in a
  throwaway venv + tiny stub `.so`s for missing X11/GL libs (never called headless).
- Verified: `bpy.app.version_string == 5.0.1`, GLB export + Cycles renders run cleanly.
- On a normal machine just `sudo apt-get install -y blender` — the same scripts run via
  `blender --background --python …`. Use the wrappers:
  - `blender_scripts/setup_headless_blender.sh` — installs either way + verifies
  - `blender_scripts/run_headless.sh <script.py>` — runs a generator with what exists
- The venv/stubs live in `/tmp` on purpose (not committed).

## Conventions (all items)

- **GLB only** (no OBJ/FBX unless requested).
- Y-up, grounded at `Y=0`, centred X/Z, forward = `-Z`, dimensions in Roblox studs.
- Stylized flat-shaded low-poly; named parts; keep under ~5k tris for tools/pets.
- Asset names match Luau hooks:
  - Tools → `Tool_<Kind>` (`Tool_WateringCan`, `Tool_HarvestBasket`, `Tool_SkyPickaxe`, `Tool_CelestialBlade`)
  - Pets → `Pet_<key>`, Bosses → `Boss_<id>`, Conservatory → `Conservatory`
- Tools/crops: **one clean base mesh**; tiers/stages are material or staged variants.

## Queue (core loop order)

1. ✅ **Watering Can** — `Tool_WateringCan.glb` (+ T1/T7/T21/T25 variants) — committed `c8b60c8`
2. ✅ **Garden Plot + Sunberry** (3 stages + Golden/Galaxy) — committed `d159638`
3. ✅ **Harvest Basket** — `Tool_HarvestBasket.glb` (+ T1/T7/T21/T25) — committed `9d6b27d`
4. 🔨 **Sky Pickaxe** — `Tool_SkyPickaxe.glb` (+ T1/T7/T21/T25) — built, awaiting review
5. Celestial Blade (upgrade existing GLB)
6. Conservatory
7. Remaining crops → houses → lands → ores/relics → pets → bosses → environment kits
