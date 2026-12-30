#!/usr/bin/env python3
"""
Co-Op Sky Greenhouse — Item #2: Garden Plot + Sunberry (3 stages)
================================================================
Procedural bpy generators for:
  * GardenPlot            — reusable wooden planter (soil, furrows, trim,
                            corner posts, brass finials, irrigation spigot)
  * Crop_Sunberry_Stage1  — seed / sprout (mound, seed coat, 2 seed leaves)
  * Crop_Sunberry_Stage2  — mid-growth (stem, 4 leaves, unripe buds)
  * Crop_Sunberry_Stage3  — mature berry cluster (7 berries, 5 leaves)
                            + Golden / Galaxy baked material variants

Design targets (many plots on screen at once):
  * merged-by-material parts (plot = 5 meshes, crops = 4-6 meshes)
  * icosphere berries (80 tris), custom ~24-tri leaves, 6-12 seg primitives
  * plot < ~700 tris, crops < ~1,200 tris each

Matches the game: plot proportions/colours from FarmManager.ensurePlots
(wood planter frame, dark trim caps, brass finials/spigot, soil palette),
Sunberry family/colours from GameConfig (fruit 255,215,0) and FarmVisuals
(mutation colours Golden 255,200,60 / Galaxy 170,120,255; 7-berry cluster).

Run headless:
    assets/blender_scripts/run_headless.sh assets/blender_scripts/garden_plot_sunberry/build_garden_plot_sunberry.py

Env knobs:
    SUNBERRY_MUTATION=normal|golden|galaxy   # single-crop export mode (default exports all)

Roblox naming (CustomAssets): GardenPlot, Crop_Sunberry_Stage{1,2,3}
(+ _Golden / _Galaxy on Stage3). Note: no Luau spawn hook exists for plots/
crops yet — FarmManager/FarmVisuals build Parts today. These GLBs are
ready to wire via AssetLoader.TrySpawnModel("Crop_Sunberry_Stage3", ...)
when that hook is added; the preview demonstrates the intended look.
"""

from __future__ import annotations

import math
import os
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parents[2]
EXPORTS_DIR = REPO_ROOT / "assets" / "exports"
EXPORTS_DIR.mkdir(parents=True, exist_ok=True)

# Game palette (GameConfig.Palette / Visual)
SOIL = (82, 54, 34)
SOIL_DARK = (48, 30, 18)
WOOD = (142, 92, 52)
WOOD_DARK = (92, 56, 30)
BRASS = (214, 168, 78)
LEAF = (68, 156, 84)
LEAF_DARK = (44, 114, 62)
SUNBERRY = (255, 215, 0)
BUD = (168, 208, 88)

MUTATIONS = {
    "normal": {"rgb": SUNBERRY, "metallic": 0.05, "roughness": 0.35, "emission": None, "strength": 0.0},
    "golden": {"rgb": (255, 175, 20), "metallic": 0.55, "roughness": 0.22, "emission": (255, 160, 10), "strength": 0.25},  # deepened from Luau (255,200,60) so mutated fruit reads distinct from Normal under bright sky lighting
    "galaxy": {"rgb": (170, 120, 255), "metallic": 0.25, "roughness": 0.30, "emission": (150, 100, 255), "strength": 0.70},
}
SOIL_TOP_Z = 0.825  # crop pivot height on the plot (used by preview/renders)


# ---------------------------------------------------------------------------
def srgb_to_linear(rgb):
    def f(c):
        c = c / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(f(c) for c in rgb)


def make_material(name, rgb, metallic=0.0, roughness=0.6, emission_rgb=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        def setv(names, value):
            for n in names:
                if n in bsdf.inputs:
                    bsdf.inputs[n].default_value = value
                    return
        setv(["Base Color"], (*srgb_to_linear(rgb), 1.0))
        setv(["Metallic"], metallic)
        setv(["Roughness"], roughness)
        if emission_rgb is not None:
            setv(["Emission Color", "Emission"], (*srgb_to_linear(emission_rgb), 1.0))
            setv(["Emission Strength"], emission_strength)
    return mat


def assign(obj, mat):
    if mat:
        obj.data.materials.append(mat)
    return obj


def shade(obj, smooth=False):
    try:
        for p in obj.data.polygons:
            p.use_smooth = smooth
    except Exception:
        pass
    return obj


def clean_scene():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for coll in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for block in list(coll):
            try:
                coll.remove(block)
            except Exception:
                pass


def add_box(name, size, mat, loc=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    assign(obj, mat)
    return shade(obj, False)


def add_cone(name, radius1, radius2, depth, vertices=10, mat=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius1, radius2=radius2,
                                    depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return shade(obj, False)


def add_cylinder(name, radius, depth, vertices=8, mat=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth,
                                        location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return shade(obj, False)


def add_ico(name, radius, mat=None, loc=(0, 0, 0), subdivisions=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return shade(obj, False)


def add_uv_sphere(name, radius, mat=None, loc=(0, 0, 0), scale=(1, 1, 1), segments=8, rings=6, smooth=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    assign(obj, mat)
    return shade(obj, smooth)


def tube_mesh(name, points, radius, mat, radial_segments=6):
    pts = [Vector(p) for p in points]
    verts, faces, rings = [], [], []
    for i, p in enumerate(pts):
        if i == 0:
            tangent = (pts[1] - pts[0]).normalized()
        elif i == len(pts) - 1:
            tangent = (pts[-1] - pts[-2]).normalized()
        else:
            tangent = (pts[i + 1] - pts[i - 1]).normalized()
        ref = Vector((1, 0, 0))
        if abs(tangent.dot(ref)) > 0.9:
            ref = Vector((0, 1, 0))
        binormal = tangent.cross(ref).normalized()
        normal = binormal.cross(tangent).normalized()
        ring = []
        for j in range(radial_segments):
            a = 2 * math.pi * j / radial_segments
            ring.append(len(verts))
            verts.append(tuple(p + (normal * math.cos(a) + binormal * math.sin(a)) * radius))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for j in range(radial_segments):
            j2 = (j + 1) % radial_segments
            faces.append((rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]))
    c0 = len(verts); verts.append(tuple(pts[0]))
    c1 = len(verts); verts.append(tuple(pts[-1]))
    for j in range(radial_segments):
        j2 = (j + 1) % radial_segments
        faces.append((c0, rings[0][j2], rings[0][j]))
        faces.append((c1, rings[-1][j], rings[-1][j2]))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    assign(obj, mat)
    return shade(obj, False)


def merge_objects(objs, new_name, smooth=False):
    bpy.context.view_layer.update()
    verts, faces = [], []
    for ob in objs:
        mw = ob.matrix_world
        base = len(verts)
        for v in ob.data.vertices:
            verts.append(tuple(mw @ v.co))
        for p in ob.data.polygons:
            faces.append(tuple(base + i for i in p.vertices))
    mesh = bpy.data.meshes.new(new_name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    out = bpy.data.objects.new(new_name, mesh)
    bpy.context.collection.objects.link(out)
    if objs and objs[0].data.materials:
        out.data.materials.append(objs[0].data.materials[0])
    for ob in objs:
        bpy.data.objects.remove(ob, do_unlink=True)
    return shade(out, smooth)


def make_leaf(name, length=1.0, width=0.30, thickness=0.07, curl=0.22, mat=None):
    """Pointed low-poly leaf along +X (base at origin, tip at +X), slight upward curl."""
    sections = [(0.0, 0.0), (0.35, 1.0), (0.75, 0.72), (1.0, 0.0)]  # (t, width_factor)
    verts, faces = [], []
    for (t, wf) in sections:
        x = t * length
        zc = curl * length * (t ** 2)
        w = width * wf
        th = thickness * max(wf, 0.15)
        verts += [(x, -w, zc), (x, 0, zc + th), (x, w, zc), (x, 0, zc - th)]
    for s in range(len(sections) - 1):
        a, b = s * 4, (s + 1) * 4
        for k in range(4):
            k2 = (k + 1) % 4
            faces.append((a + k, b + k, b + k2, a + k2))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    assign(obj, mat)
    return shade(obj, False)


def place_leaf(leaf, pos, yaw_deg, pitch_deg):
    """pitch_deg > 0 = droop downward. Leaf local +X = outward direction."""
    yaw = math.radians(yaw_deg)
    pitch = math.radians(pitch_deg)
    fwd = Vector((math.cos(yaw) * math.cos(pitch), math.sin(yaw) * math.cos(pitch), -math.sin(pitch)))
    up = Vector((0, 0, 1))
    zax = (up - fwd * up.dot(fwd)).normalized()
    yax = zax.cross(fwd).normalized()
    m = Matrix((fwd, yax, zax)).transposed().to_4x4()
    m.translation = Vector(pos)
    leaf.matrix_world = m
    return leaf


def finish(root_name, parts):
    """Centre XZ, ground Z=0, parent under a named root empty."""
    bpy.context.view_layer.update()
    corners = []
    for ob in parts:
        for c in ob.bound_box:
            corners.append(ob.matrix_world @ Vector(c))
    min_c = Vector((min(v.x for v in corners), min(v.y for v in corners), min(v.z for v in corners)))
    max_c = Vector((max(v.x for v in corners), max(v.y for v in corners), max(v.z for v in corners)))
    centre = (min_c + max_c) / 2
    offset = Vector((-centre.x, -centre.y, -min_c.z))
    root = bpy.data.objects.new(root_name, None)
    bpy.context.collection.objects.link(root)
    for ob in parts:
        ob.location = Vector(ob.location) + offset
        ob.parent = root
        ob.matrix_parent_inverse = root.matrix_world.inverted()
    dims = max_c - min_c
    tris = sum(len(ob.data.polygons) for ob in parts)
    print(f"[{root_name}] parts={len(parts)} tris~{tris} dims(X,Y,Z)=({dims.x:.2f},{dims.y:.2f},{dims.z:.2f})")
    return root


def export_glb(root, filepath: Path):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in bpy.context.scene.objects:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = root
    try:
        bpy.ops.export_scene.gltf(filepath=str(filepath), export_format='GLB', export_apply=True)
    except TypeError:
        bpy.ops.export_scene.gltf(filepath=str(filepath), export_format='GLB')
    print(f"[{root.name}] exported -> {filepath} ({filepath.stat().st_size/1024:.1f} KB)")


# ---------------------------------------------------------------------------
# Garden Plot
# ---------------------------------------------------------------------------
def build_plot():
    clean_scene()
    M = {
        "Soil": make_material("Soil", SOIL, roughness=0.95),
        "SoilDark": make_material("SoilDark", (66, 42, 26), roughness=1.0),
        "Wood": make_material("PlanterWood", WOOD, roughness=0.85),
        "Trim": make_material("PlanterTrim", WOOD_DARK, roughness=0.8),
        "Brass": make_material("Brass", BRASS, metallic=0.9, roughness=0.3),
    }
    parts = []
    # soil block + furrows
    parts.append(add_box("Soil", (5.9, 5.9, 0.55), M["Soil"], (0, 0, 0.55)))
    furrows = [add_box("Furrow", (5.5, 0.38, 0.09), M["SoilDark"], (0, y, 0.87)) for y in (-1.7, 0, 1.7)]
    parts.append(merge_objects(furrows, "SoilFurrows"))
    # wooden walls
    walls = [
        add_box("WallF", (6.7, 0.55, 1.05), M["Wood"], (0, 3.02, 0.72)),
        add_box("WallB", (6.7, 0.55, 1.05), M["Wood"], (0, -3.02, 0.72)),
        add_box("WallL", (0.55, 5.5, 1.05), M["Wood"], (-3.02, 0, 0.72)),
        add_box("WallR", (0.55, 5.5, 1.05), M["Wood"], (3.02, 0, 0.72)),
    ]
    parts.append(merge_objects(walls, "PlanterWalls"))
    # plinth + trim caps + corner posts (dark wood)
    trim = [add_box("BasePlinth", (6.6, 6.6, 0.30), M["Trim"], (0, 0, 0.15))]
    trim += [
        add_box("CapF", (7.0, 0.80, 0.18), M["Trim"], (0, 3.02, 1.32)),
        add_box("CapB", (7.0, 0.80, 0.18), M["Trim"], (0, -3.02, 1.32)),
        add_box("CapL", (0.80, 5.6, 0.18), M["Trim"], (-3.02, 0, 1.32)),
        add_box("CapR", (0.80, 5.6, 0.18), M["Trim"], (3.02, 0, 1.32)),
    ]
    for sx in (-1, 1):
        for sy in (-1, 1):
            trim.append(add_box("CornerPost", (0.62, 0.62, 1.50), M["Trim"], (sx * 3.18, sy * 3.18, 0.85)))
    parts.append(merge_objects(trim, "PlanterTrim"))
    # brass finials + irrigation spigot (front = +Y -> glTF -Z)
    brass = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            brass.append(add_uv_sphere("Finial", 0.21, M["Brass"], (sx * 3.18, sy * 3.18, 1.72), scale=(1, 1, 0.85)))
    brass.append(add_cylinder("SpigotPipe", 0.07, 0.42, vertices=8, mat=M["Brass"], loc=(0, 3.34, 1.02)))
    brass.append(add_cylinder("SpigotNozzle", 0.055, 0.30, vertices=8, mat=M["Brass"],
                              loc=(0, 3.46, 1.16), rot=(math.radians(90), 0, 0)))
    parts.append(merge_objects(brass, "BrassTrim"))
    return finish("GardenPlot", parts)


# ---------------------------------------------------------------------------
# Sunberry crops
# ---------------------------------------------------------------------------
def build_crop(stage: int, mutation: str = "normal"):
    clean_scene()
    mut = MUTATIONS[mutation]
    M = {
        "Stem": make_material("Stem", LEAF_DARK, roughness=0.85),
        "Leaf": make_material("Leaf", LEAF, roughness=0.75),
        "LeafDark": make_material("LeafDark", LEAF_DARK, roughness=0.85),
        "Fruit": make_material("Fruit", mut["rgb"], metallic=mut["metallic"], roughness=mut["roughness"],
                               emission_rgb=mut["emission"], emission_strength=mut["strength"]),
        "Bud": make_material("Bud", BUD, roughness=0.55),
        "Soil": make_material("Soil", SOIL, roughness=0.95),
        "Seed": make_material("Seed", (176, 128, 78), roughness=0.7),
    }
    parts = []
    if stage == 1:
        parts.append(add_cone("RootMound", 0.52, 0.34, 0.20, vertices=10, mat=M["Soil"], loc=(0, 0, 0.10)))
        stem = add_cone("Stem", 0.075, 0.05, 0.55, vertices=7, mat=M["Stem"], loc=(0, 0, 0.42))
        parts.append(stem)
        # split seed coat leaning at the base
        coat = add_uv_sphere("SeedCoat", 0.13, M["Seed"], (0.13, 0.05, 0.20), scale=(1, 0.75, 0.55))
        coat.rotation_euler = (0, math.radians(35), 0)
        parts.append(coat)
        leaves = []
        for i, yaw in enumerate((35, 215)):
            leaf = make_leaf(f"SeedLeaf{i}", length=0.50, width=0.12, thickness=0.035, curl=0.18, mat=M["Leaf"])
            place_leaf(leaf, (0, 0, 0.66), yaw, pitch_deg=-10)  # near-horizontal cotyledons
            leaves.append(leaf)
        parts.append(merge_objects(leaves, "Leaves"))
        return finish("Crop_Sunberry_Stage1", parts)

    if stage == 2:
        H = 1.35
        parts.append(add_cone("RootMound", 0.66, 0.44, 0.24, vertices=10, mat=M["Soil"], loc=(0, 0, 0.12)))
        stem_objs = [add_cone("Stem", 0.10, 0.06, H, vertices=7, mat=M["Stem"], loc=(0, 0, 0.20 + H / 2))]
        bud_spots = [(0.0, 0.0, H + 0.34)]
        for yaw_deg, zz in ((35, H - 0.08), (155, H - 0.22), (265, H - 0.10)):
            a = math.radians(yaw_deg)
            end = Vector((math.cos(a) * 0.42, math.sin(a) * 0.42, zz + 0.10))
            mid = Vector((math.cos(a) * 0.22, math.sin(a) * 0.22, zz - 0.06))
            stem_objs.append(tube_mesh("Branch", [(0, 0, zz - 0.12), tuple(mid), tuple(end)], 0.035, M["Stem"]))
            bud_spots.append(tuple(end + Vector((0, 0, 0.10))))
        parts.append(merge_objects(stem_objs, "Stem"))
        light, dark = [], []
        for i, (yaw, zz, pitch, ln) in enumerate([(20, 0.62, 20, 0.95), (140, 0.80, 24, 1.05),
                                                 (250, 0.98, 18, 0.92), (330, 1.12, 30, 0.85)]):
            leaf = make_leaf(f"Leaf{i}", length=ln, width=0.155, thickness=0.05, curl=0.28,
                             mat=M["Leaf"] if i % 2 == 0 else M["LeafDark"])
            place_leaf(leaf, (0, 0, zz), yaw, pitch)
            (light if i % 2 == 0 else dark).append(leaf)
        parts.append(merge_objects(light, "LeavesLight"))
        parts.append(merge_objects(dark, "LeavesDark"))
        buds = [add_uv_sphere("Bud", r, M["Bud"], loc=p, segments=8, rings=6, smooth=True) for p, r in
                zip(bud_spots, (0.15, 0.12, 0.13, 0.11))]
        parts.append(merge_objects(buds, "Buds", smooth=True))
        return finish("Crop_Sunberry_Stage2", parts)

    # Stage 3 — mature
    H = 1.90
    parts.append(add_cone("RootMound", 0.72, 0.48, 0.26, vertices=10, mat=M["Soil"], loc=(0, 0, 0.13)))
    berry_spots = [(Vector((0, 0, H + 0.30)), 0.34)]  # main fruit
    for k in range(6):
        a = math.radians(k * 60 + 18)
        berry_spots.append((Vector((math.cos(a) * 0.40, math.sin(a) * 0.40,
                                     H + 0.02 + (0.14 if k % 2 == 0 else -0.04))), 0.23))
    stem_objs = [add_cone("Stem", 0.115, 0.065, H, vertices=7, mat=M["Stem"], loc=(0, 0, 0.22 + H / 2))]
    crown = Vector((0, 0, H + 0.02))
    for (bp, _r) in berry_spots[1:]:
        mid = crown.lerp(bp, 0.5) + Vector((0, 0, 0.05))
        stem_objs.append(tube_mesh("Branch", [tuple(crown), tuple(mid), tuple(bp + Vector((0, 0, -0.10)))],
                                   0.032, M["Stem"]))
    parts.append(merge_objects(stem_objs, "Stem"))
    light, dark = [], []
    leaf_specs = [(-30, 0.85, 22, 1.18), (60, 1.05, 26, 1.10), (150, 0.95, 20, 1.22),
                  (225, 1.22, 28, 1.02), (318, 1.40, 16, 0.95)]
    for i, (yaw, zz, pitch, ln) in enumerate(leaf_specs):
        leaf = make_leaf(f"Leaf{i}", length=ln, width=0.17, thickness=0.055, curl=0.26,
                         mat=M["Leaf"] if i % 2 == 0 else M["LeafDark"])
        place_leaf(leaf, (0, 0, zz), yaw, pitch)
        (light if i % 2 == 0 else dark).append(leaf)
    parts.append(merge_objects(light, "LeavesLight"))
    parts.append(merge_objects(dark, "LeavesDark"))
    berries = [add_uv_sphere("Berry", r, M["Fruit"], loc=tuple(p), segments=9, rings=7, smooth=True)
               for (p, r) in berry_spots]
    parts.append(merge_objects(berries, "FruitCluster", smooth=True))
    mat_name = {"normal": "Crop_Sunberry_Stage3", "golden": "Crop_Sunberry_Stage3_Golden",
                "galaxy": "Crop_Sunberry_Stage3_Galaxy"}[mutation]
    return finish(mat_name, parts)


def main():
    mode = os.environ.get("SUNBERRY_MUTATION", "").strip().lower()
    if mode in MUTATIONS:
        if mode == "normal":
            for stage in (1, 2, 3):
                root = build_crop(stage, "normal")
                export_glb(root, EXPORTS_DIR / f"{root.name}.glb")
        else:
            root = build_crop(3, mode)
            export_glb(root, EXPORTS_DIR / f"{root.name}.glb")
        return
    if mode:
        print(f"Unknown SUNBERRY_MUTATION={mode!r} (normal|golden|galaxy)", file=sys.stderr)
        sys.exit(2)

    root = build_plot()
    export_glb(root, EXPORTS_DIR / "GardenPlot.glb")
    for stage in (1, 2, 3):
        root = build_crop(stage, "normal")
        export_glb(root, EXPORTS_DIR / f"{root.name}.glb")
    for mutation in ("golden", "galaxy"):
        root = build_crop(3, mutation)
        export_glb(root, EXPORTS_DIR / f"{root.name}.glb")


if __name__ == "__main__":
    main()
