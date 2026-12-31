#!/usr/bin/env python3
"""
Co-Op Sky Greenhouse — Item #4: Sky Pickaxe (Tool_SkyPickaxe)
=============================================================
Procedural bpy pickaxe following the approved reference art: dark wood
shaft (Handle grip node), leather spiral wrap, brass pommel, silver
head collar with X straps, twin faceted crystal blades, top crystal
spike, glow crest gem + blade tips.

One clean base mesh; tier variants swap Primary (crystal/blades) /
Accent (collar metal) / Glow (gems) using ToolManager RANK_STYLES.
ShaftWood / Leather / Trim brass stay constant across tiers.

Run headless:
    assets/blender_scripts/run_headless.sh assets/blender_scripts/sky_pickaxe/build_sky_pickaxe.py
    SKY_PICKAXE_TIER=7 ...                    # single style -> Tool_SkyPickaxe.glb
    SKY_PICKAXE_EXPORT_VARIANTS=1 ...         # base + T1/T7/T21/T25

Roblox wiring: Import 3D -> rename `Tool_SkyPickaxe` ->
ReplicatedStorage/CustomAssets. Name matches
AssetLoader.TrySpawnModel("Tool_SkyPickaxe", AssetIds.Tools.CrystalPickaxe)
in ToolManager.buildSkyPickaxe. NOTE: blades span X in the model (display
orientation per reference art); if you prefer the Luau Parts forward-strike
orientation in-hand, add ~90deg yaw to the pickaxe Grip CFrame in
ToolManager. The `Handle` shaft node is the grip target either way.

Model: Y-up (glTF), pommel point grounded at Y=0, centred X/Z, ~4.05 tall.
"""

from __future__ import annotations

import math
import os
import sys
from pathlib import Path

import bpy
from mathutils import Vector

SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parents[2]
EXPORTS_DIR = REPO_ROOT / "assets" / "exports"
EXPORTS_DIR.mkdir(parents=True, exist_ok=True)
ASSET_NAME = "Tool_SkyPickaxe"

RANK_STYLES = {
    1:  {"name": "Wood",      "primary": (134, 92, 54),   "accent": (178, 128, 76),  "glow": (120, 210, 255), "rough": 0.7,  "metal": 0.05},
    7:  {"name": "Gold",      "primary": (232, 184, 58),  "accent": (255, 228, 128), "glow": (255, 216, 92),  "rough": 0.28, "metal": 0.95},
    21: {"name": "Celestial", "primary": (228, 206, 128), "accent": (148, 238, 255), "glow": (168, 246, 255), "rough": 0.25, "metal": 0.90},
    25: {"name": "Omega",     "primary": (255, 214, 88),  "accent": (255, 252, 238), "glow": (128, 252, 255), "rough": 0.18, "metal": 1.00},
}
SIGNATURE_STYLE = {
    "name": "Signature Crystal",
    "primary": (38, 182, 214),    # cyan crystal blades (reference, deepened for readability)
    "accent": (176, 186, 198),    # silver collar metal
    "glow": (96, 224, 248),
    "rough": 0.32, "metal": 0.05,
}
SHAFT_WOOD = (66, 50, 35)
LEATHER = (140, 94, 52)
TRIM_BRASS = (212, 168, 74)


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


def add_cone(name, radius1, radius2, depth, vertices=8, mat=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius1, radius2=radius2,
                                    depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return shade(obj, False)


def add_cylinder(name, radius, depth, vertices=10, mat=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth,
                                        location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return shade(obj, False)


def add_box(name, size, mat, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    assign(obj, mat)
    return shade(obj, False)


def add_uv_sphere(name, radius, mat=None, loc=(0, 0, 0), scale=(1, 1, 1), segments=8, rings=6, smooth=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    assign(obj, mat)
    return shade(obj, smooth)


def add_torus(name, major_radius, minor_radius, mat=None, loc=(0, 0, 0), rot=(0, 0, 0),
              major_segments=12, minor_segments=6):
    bpy.ops.mesh.primitive_torus_add(major_radius=major_radius, minor_radius=minor_radius,
                                     major_segments=major_segments, minor_segments=minor_segments,
                                     location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return obj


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


def merge_objects(objs, new_name):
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
    out.name = new_name
    return shade(out, False)


def look_rotation(direction):
    return Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized())


def make_blade(name, side, mat):
    """Faceted crystal blade: ribbon of rectangular stations from collar to tip.
    Spine (outward x, centre z, half-height, half-thickness):"""
    spine = [
        (0.12, 3.40, 0.135, 0.105),
        (0.52, 3.48, 0.155, 0.095),
        (0.95, 3.44, 0.135, 0.078),
        (1.32, 3.30, 0.100, 0.058),
        (1.60, 3.12, 0.060, 0.040),
        (1.80, 2.88, 0.014, 0.016),
    ]
    verts, faces = [], []
    stations = []
    for (x, zc, hh, ht) in spine:
        X = side * x
        # diamond cross-section (top, front ridge, bottom, back ridge) for faceted crystal light-play
        idx = [len(verts), len(verts) + 1, len(verts) + 2, len(verts) + 3]
        verts += [(X, 0, zc + hh), (X, ht, zc), (X, 0, zc - hh), (X, -ht, zc)]
        stations.append(idx)
    for i in range(len(stations) - 1):
        a, b = stations[i], stations[i + 1]
        for k in range(4):
            k2 = (k + 1) % 4
            quad = (a[k], a[k2], b[k2], b[k]) if side > 0 else (a[k], b[k], b[k2], a[k2])
            faces.append(quad if side > 0 else tuple(reversed(quad)))
    # root cap fan (embedded in collar anyway)
    faces.append(tuple(stations[0]) if side > 0 else tuple(reversed(stations[0])))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    assign(obj, mat)
    return shade(obj, False)


# ---------------------------------------------------------------------------
def build_pickaxe(style):
    clean_scene()
    is_signature = style["name"].startswith("Signature")
    M = {
        "Primary": make_material(
            "Primary", style["primary"], metallic=style["metal"], roughness=style["rough"],
            emission_rgb=style["glow"] if is_signature else None,
            emission_strength=0.12 if is_signature else 0.0),
        "Accent": make_material("Accent", style["accent"], metallic=0.95, roughness=0.28),
        "Glow": make_material("Glow", style["glow"], metallic=0.0, roughness=0.2,
                              emission_rgb=style["glow"], emission_strength=1.1),
        "ShaftWood": make_material("ShaftWood", SHAFT_WOOD, roughness=0.85),
        "Leather": make_material("Leather", LEATHER, roughness=0.8),
        "Trim": make_material("Trim", TRIM_BRASS, metallic=0.9, roughness=0.3),
    }
    if style["name"] == "Wood":  # tier-1 collar is wood, not metal
        M["Accent"] = make_material("Accent", style["accent"], metallic=0.05, roughness=0.75)

    parts = []

    # --- shaft (Handle grip node) -------------------------------------------
    parts.append(add_cone("Handle", radius1=0.115, radius2=0.135, depth=2.95, vertices=10,
                          mat=M["ShaftWood"], loc=(0, 0, 1.72)))

    # --- brass pommel ---------------------------------------------------------
    pommel = [
        add_cone("PommelSpike", radius1=0.02, radius2=0.19, depth=0.34, vertices=8,
                 mat=M["Trim"], loc=(0, 0, 0.17)),
        add_cylinder("PommelCollar", radius=0.165, depth=0.12, vertices=8, mat=M["Trim"], loc=(0, 0, 0.38)),
        add_torus("PommelRing", major_radius=0.145, minor_radius=0.032, mat=M["Trim"], loc=(0, 0, 0.46)),
    ]
    parts.append(merge_objects(pommel, "Pommel"))

    # --- leather spiral wrap ----------------------------------------------------
    wrap_pts = []
    turns, steps = 4.0, 40
    for i in range(steps + 1):
        t = i / steps
        a = t * turns * 2 * math.pi
        z = 0.78 + t * 1.15
        r = 0.132 + t * 0.006
        wrap_pts.append((math.cos(a) * r, math.sin(a) * r, z))
    parts.append(tube_mesh("LeatherWrap", wrap_pts, 0.056, M["Leather"], radial_segments=6))

    # --- head collar (Accent) ---------------------------------------------------
    collar = [
        add_cylinder("CollarBarrel", radius=0.24, depth=0.55, vertices=8, mat=M["Accent"], loc=(0, 0, 3.24)),
        add_cone("CollarSkirt", radius1=0.17, radius2=0.29, depth=0.16, vertices=8, mat=M["Accent"], loc=(0, 0, 3.00)),
        add_torus("CollarTopRing", major_radius=0.23, minor_radius=0.04, mat=M["Accent"], loc=(0, 0, 3.50)),
    ]
    for sy in (1, -1):  # X straps on front/back faces (reference signature): rotate about Y in the XZ face plane
        for rz in (42, -42):
            collar.append(add_box("CollarStrap", (0.46, 0.06, 0.13), M["Accent"],
                                  (0, sy * 0.235, 3.28), rot=(0, math.radians(rz), 0)))
    parts.append(merge_objects(collar, "HeadCollar"))

    # --- crystal blades + top spike (Primary, merged) ---------------------------
    crystal = [
        make_blade("BladeR", +1, M["Primary"]),
        make_blade("BladeL", -1, M["Primary"]),
        add_cone("TopSpikeUpper", radius1=0.17, radius2=0.0, depth=0.52, vertices=6,
                 mat=M["Primary"], loc=(0, 0, 3.78)),
        add_cone("TopSpikeLower", radius1=0.0, radius2=0.17, depth=0.30, vertices=6,
                 mat=M["Primary"], loc=(0, 0, 3.44)),
    ]
    parts.append(merge_objects(crystal, "CrystalBlades"))

    # --- glow crest gem + blade tips ---------------------------------------------
    gems = [
        add_uv_sphere("CrestGemF", 0.095, M["Glow"], (0, 0.255, 3.28),
                      scale=(0.85, 0.55, 1.2), segments=8, rings=6, smooth=True),
        add_uv_sphere("CrestGemB", 0.095, M["Glow"], (0, -0.255, 3.28),
                      scale=(0.85, 0.55, 1.2), segments=8, rings=6, smooth=True),
    ]
    parts.append(merge_objects(gems, "CrestGem"))
    tips = []
    for sx in (1, -1):
        tip = Vector((sx * 1.80, 0, 2.88))
        direction = Vector((sx * 0.20, 0, -0.24)).normalized()
        cone = add_cone("BladeTip", radius1=0.050, radius2=0.0, depth=0.20, vertices=6,
                        mat=M["Glow"], loc=tuple(tip + direction * 0.0))
        cone.rotation_mode = 'QUATERNION'
        cone.rotation_quaternion = look_rotation(direction)
        tips.append(cone)
    parts.append(merge_objects(tips, "BladeTips"))

    # --- centre + ground + root ---------------------------------------------------
    bpy.context.view_layer.update()
    corners = []
    for ob in parts:
        for c in ob.bound_box:
            corners.append(ob.matrix_world @ Vector(c))
    min_c = Vector((min(v.x for v in corners), min(v.y for v in corners), min(v.z for v in corners)))
    max_c = Vector((max(v.x for v in corners), max(v.y for v in corners), max(v.z for v in corners)))
    centre = (min_c + max_c) / 2
    offset = Vector((-centre.x, -centre.y, -min_c.z))
    root = bpy.data.objects.new(ASSET_NAME, None)
    bpy.context.collection.objects.link(root)
    for ob in parts:
        ob.location = Vector(ob.location) + offset
        ob.parent = root
        ob.matrix_parent_inverse = root.matrix_world.inverted()
    dims = max_c - min_c
    print(f"[{ASSET_NAME}] style={style['name']} parts={len(parts)} dims(X,Y,Z)=({dims.x:.2f},{dims.y:.2f},{dims.z:.2f})")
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
    print(f"[{ASSET_NAME}] exported -> {filepath} ({filepath.stat().st_size/1024:.1f} KB)")


def main():
    tier_env = os.environ.get("SKY_PICKAXE_TIER", "").strip()
    export_variants = os.environ.get("SKY_PICKAXE_EXPORT_VARIANTS", "") in ("1", "true", "True")
    if tier_env:
        tier = int(tier_env)
        style = RANK_STYLES.get(tier)
        if style is None:
            print(f"Unknown tier {tier}; available: {sorted(RANK_STYLES)}", file=sys.stderr)
            sys.exit(2)
        root = build_pickaxe(style)
        export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}.glb")
        return
    root = build_pickaxe(SIGNATURE_STYLE)
    export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}.glb")
    if export_variants:
        for tier, style in sorted(RANK_STYLES.items()):
            root = build_pickaxe(style)
            export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}_T{tier}_{style['name']}.glb")


if __name__ == "__main__":
    main()
