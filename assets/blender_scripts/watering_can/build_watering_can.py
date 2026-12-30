#!/usr/bin/env python3
"""
Co-Op Sky Greenhouse — Item #1: Watering Can (Tool_WateringCan)
================================================================
Procedural, stylized low-poly watering can generated with Blender's Python
API (`bpy`). One clean base mesh; tier variants are material/glow swaps
(Primary / Accent / Glow slots) driven by the game's 25 RANK_STYLES table
in `roblox-repo/src/ServerScriptService/ToolManager.server.luau`.

Run headless (pick whichever Blender you have):
    blender --background --python assets/blender_scripts/watering_can/build_watering_can.py
    # or, with the PyPI `bpy` module (see assets/blender_scripts/setup_headless_blender.sh):
    python assets/blender_scripts/watering_can/build_watering_can.py

Tier variant baking:
    WATERING_CAN_TIER=7 python build_watering_can.py        # single style -> Tool_WateringCan.glb
    WATERING_CAN_EXPORT_VARIANTS=1 python build_watering_can.py  # base + T1/T7/T21/T25 GLBs

Roblox wiring: import the GLB in Studio (Import 3D), rename the Model to
`Tool_WateringCan`, drop it in `ReplicatedStorage/CustomAssets`.
`ToolManager.tryBuildCustomTool("WateringCan", "WateringCan", ...)` ->
`AssetLoader.TrySpawnModel("Tool_WateringCan", AssetIds.Tools.WateringCan)`
will pick it up automatically. The `Handle` node is intentionally the rear
carry handle (ToolManager finds/renames it as the Tool Handle grip part).

Output conventions (shared by all future items):
  - glTF/GLB, Y-up, spout faces -Z (Roblox convention used by existing kits)
  - grounded at Y=0, centred on X/Z, dimensions in Roblox studs
  - named parts, flat-shaded low-poly, < ~3k triangles
"""

from __future__ import annotations

import json
import math
import os
import sys
from pathlib import Path

import bpy
from mathutils import Vector

# --------------------------------------------------------------------------
# Paths (works under `blender --background --python` AND plain `python`+bpy)
# --------------------------------------------------------------------------
SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parents[2]  # assets/blender_scripts/watering_can -> repo root
EXPORTS_DIR = REPO_ROOT / "assets" / "exports"
EXPORTS_DIR.mkdir(parents=True, exist_ok=True)

ASSET_NAME = "Tool_WateringCan"  # must match AssetLoader "Tool_" .. "WateringCan"

# --------------------------------------------------------------------------
# Tier styles — RGB copied from ToolManager RANK_STYLES (ToolManager.luau:24+)
# primary / accent / glow per rank. Base ("Signature") style follows the
# approved reference art: emerald enamel body + gold trim + cyan glow.
# --------------------------------------------------------------------------
RANK_STYLES = {
    1:  {"name": "Wood",      "primary": (134, 92, 54),   "accent": (178, 128, 76),  "glow": (120, 210, 255), "rough": 0.85, "metal": 0.05},
    7:  {"name": "Gold",      "primary": (232, 184, 58),  "accent": (255, 228, 128), "glow": (255, 216, 92),  "rough": 0.30, "metal": 0.95},
    21: {"name": "Celestial", "primary": (228, 206, 128), "accent": (148, 238, 255), "glow": (168, 246, 255), "rough": 0.28, "metal": 0.90},
    25: {"name": "Omega",     "primary": (255, 214, 88),  "accent": (255, 252, 238), "glow": (128, 252, 255), "rough": 0.18, "metal": 1.00},
}
SIGNATURE_STYLE = {
    "name": "Signature Emerald",
    "primary": (14, 122, 90),     # emerald enamel (reference art)
    "accent": (212, 168, 74),     # gold trim / spout / handle
    "glow": (92, 220, 255),       # water gauge glow (matches Luau WaterGauge)
    "rough": 0.35, "metal": 0.25,
}


def srgb_to_linear(rgb):
    def f(c):
        c = c / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(f(c) for c in rgb)


def set_socket(node, names, value):
    for n in names:
        if n in node.inputs:
            node.inputs[n].default_value = value
            return


def make_material(name, rgb, metallic=0.0, roughness=0.5, emission_rgb=None,
                  emission_strength=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        set_socket(bsdf, ["Base Color"], (*srgb_to_linear(rgb), 1.0))
        set_socket(bsdf, ["Metallic"], metallic)
        set_socket(bsdf, ["Roughness"], roughness)
        set_socket(bsdf, ["Alpha"], alpha)
        if emission_rgb is not None:
            set_socket(bsdf, ["Emission Color", "Emission"],
                       (*srgb_to_linear(emission_rgb), 1.0))
            set_socket(bsdf, ["Emission Strength"], emission_strength)
    if alpha < 1.0:
        try:
            mat.surface_render_method = 'DITHERED'  # Blender 4.2+
        except Exception:
            pass
        try:
            mat.blend_method = 'BLEND'  # older Blender
        except Exception:
            pass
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


def locate(obj, loc=None, rot_euler=None, scale=None):
    if loc is not None:
        obj.location = loc
    if rot_euler is not None:
        obj.rotation_euler = rot_euler
    if scale is not None:
        obj.scale = scale
    return obj


def add_cone(name, radius1, radius2, depth, vertices=12, mat=None, loc=(0, 0, 0), smooth=False):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius1, radius2=radius2,
                                    depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return shade(obj, smooth)


def add_cylinder(name, radius, depth, vertices=16, mat=None, loc=(0, 0, 0), rot=(0, 0, 0), smooth=False):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth,
                                        location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return shade(obj, smooth)


def add_torus(name, major_radius, minor_radius, mat=None, loc=(0, 0, 0),
              rot=(0, 0, 0), major_segments=20, minor_segments=8):
    bpy.ops.mesh.primitive_torus_add(major_radius=major_radius, minor_radius=minor_radius,
                                     major_segments=major_segments,
                                     minor_segments=minor_segments,
                                     location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return obj


def add_sphere(name, radius, mat=None, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0),
               segments=12, rings=8, smooth=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings,
                                         radius=radius, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    assign(obj, mat)
    return shade(obj, smooth)


def tube_mesh(name, points, radius, mat, radial_segments=10, taper=None):
    """Swept tube along a polyline (capped). Robust for planar (YZ) handles/spouts."""
    pts = [Vector(p) for p in points]
    verts, faces = [], []
    rings = []
    for i, p in enumerate(pts):
        if i == 0:
            tangent = (pts[1] - pts[0]).normalized()
        elif i == len(pts) - 1:
            tangent = (pts[-1] - pts[-2]).normalized()
        else:
            tangent = (pts[i + 1] - pts[i - 1]).normalized()
        # binormal: prefer X axis (paths live mostly in the YZ plane)
        ref = Vector((1, 0, 0))
        if abs(tangent.dot(ref)) > 0.9:
            ref = Vector((0, 1, 0))
        binormal = tangent.cross(ref).normalized()
        normal = binormal.cross(tangent).normalized()
        r = radius[0] + (radius[1] - radius[0]) * (i / max(1, len(pts) - 1)) if taper else radius
        if isinstance(r, tuple):
            r = r[0]
        ring = []
        for j in range(radial_segments):
            a = 2 * math.pi * j / radial_segments
            v = p + (normal * math.cos(a) + binormal * math.sin(a)) * r
            ring.append(len(verts))
            verts.append(tuple(v))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for j in range(radial_segments):
            j2 = (j + 1) % radial_segments
            faces.append((rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]))
    # end caps (fans)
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
    return shade(obj, smooth=False)


def merge_objects(objs, new_name):
    """Merge mesh objects (same material) without ops/context fragility."""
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
    return shade(out, smooth=False)


def look_rotation(direction):
    """Quaternion aligning +Z to direction (for cylinder/cone parts)."""
    return Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized())


# --------------------------------------------------------------------------
# Build
# --------------------------------------------------------------------------
def clean_scene():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for coll in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for block in list(coll):
            try:
                coll.remove(block)
            except Exception:
                pass


def build_can(style):
    clean_scene()

    rough = style.get("rough", 0.4)
    metal = style.get("metal", 0.3)
    accent_metal = 0.9 if style["name"] not in ("Wood",) else 0.25
    accent_rough = 0.65 if style["name"] == "Wood" else 0.30

    M = {
        "Primary": make_material("Primary", style["primary"], metallic=metal, roughness=rough),
        "Accent": make_material("Accent", style["accent"], metallic=accent_metal, roughness=accent_rough),
        "Glow": make_material("Glow", style["glow"], metallic=0.0, roughness=0.25,
                              emission_rgb=style["glow"], emission_strength=2.2),
        "Dark": make_material("Dark", (24, 26, 30), metallic=0.4, roughness=0.6),
        "Glass": make_material("Glass", (170, 225, 245), metallic=0.0, roughness=0.08, alpha=0.32),
        "WaterTop": make_material("WaterTop", (10, 52, 66), metallic=0.0, roughness=0.30),
    }

    parts = []

    # --- Tank body: 12-sided faceted taper (reference silhouette) ----------
    parts.append(add_cone("TankBody", radius1=0.68, radius2=0.56, depth=1.35,
                          vertices=12, mat=M["Primary"], loc=(0, 0, 0.83), smooth=False))
    # --- Gold base trim + top rim + thin band ------------------------------
    parts.append(add_cone("BaseTrim", radius1=0.75, radius2=0.70, depth=0.17,
                          vertices=12, mat=M["Accent"], loc=(0, 0, 0.085), smooth=False))
    parts.append(add_torus("TopRim", major_radius=0.565, minor_radius=0.045,
                           mat=M["Accent"], loc=(0, 0, 1.51), major_segments=12, minor_segments=6))
    parts.append(add_torus("RimBand", major_radius=0.585, minor_radius=0.022,
                           mat=M["Accent"], loc=(0, 0, 1.36), major_segments=12, minor_segments=5))
    # --- Water surface just inside the opening -----------------------------
    parts.append(add_cylinder("WaterSurface", radius=0.52, depth=0.03, vertices=12,
                              mat=M["WaterTop"], loc=(0, 0, 1.50), smooth=False))

    # --- Spout: curved swept tube (front, +Y) -------------------------------
    spout_pts = [(0, 0.40, 0.52), (0, 0.68, 0.56), (0, 0.96, 0.74),
                 (0, 1.16, 1.02), (0, 1.30, 1.28), (0, 1.38, 1.46)]
    parts.append(tube_mesh("Spout", spout_pts, (0.17, 0.11), M["Accent"],
                           radial_segments=10, taper=True))
    # collar ring where spout exits body (aligned to spout's initial direction)
    collar_dir = (Vector(spout_pts[2]) - Vector(spout_pts[0])).normalized()
    collar = add_torus("SpoutCollar", major_radius=0.185, minor_radius=0.05,
                       mat=M["Accent"], loc=(0, 0.60, 0.57), major_segments=12, minor_segments=6)
    collar.rotation_mode = 'QUATERNION'
    collar.rotation_quaternion = look_rotation(collar_dir)
    parts.append(collar)

    # --- Rose head (shower face) at spout tip --------------------------------
    tip = Vector(spout_pts[-1])
    prev = Vector(spout_pts[-2])
    axis = (tip - prev).normalized()
    q = look_rotation(axis)
    rose = add_cone("RoseHead", radius1=0.15, radius2=0.30, depth=0.24, vertices=12,
                    mat=M["Accent"], loc=tuple(tip + axis * 0.10))
    rose.rotation_mode = 'QUATERNION'
    rose.rotation_quaternion = q
    parts.append(rose)
    face_c = tip + axis * 0.23
    face = add_cylinder("RoseFace", radius=0.30, depth=0.035, vertices=12,
                        mat=M["Accent"], loc=tuple(face_c))
    face.rotation_mode = 'QUATERNION'
    face.rotation_quaternion = q
    parts.append(face)
    rim = add_torus("RoseRim", major_radius=0.30, minor_radius=0.032, mat=M["Accent"],
                    loc=tuple(face_c))
    rim.rotation_mode = 'QUATERNION'
    rim.rotation_quaternion = q
    parts.append(rim)
    # perforation holes: one merged dark mesh
    u = axis.cross(Vector((1, 0, 0))).normalized()
    if u.length < 0.1:
        u = Vector((1, 0, 0))
    v = axis.cross(u).normalized()
    hole_objs = []
    offsets = [(0, 0)]
    for rr in (0.10, 0.19, 0.27):
        n = 6 if rr < 0.25 else 9
        for k in range(n):
            a = 2 * math.pi * k / n
            offsets.append((rr * math.cos(a), rr * math.sin(a)))
    for (a, b) in offsets:
        p = face_c + u * a + v * b + axis * 0.012
        h = add_cylinder("RoseHole", radius=0.020, depth=0.02, vertices=6,
                         mat=M["Dark"], loc=tuple(p))
        h.rotation_mode = 'QUATERNION'
        h.rotation_quaternion = q
        hole_objs.append(h)
    parts.append(merge_objects(hole_objs, "RoseFaceHoles"))

    # --- Rear carry handle = "Handle" node (ToolManager grip part) ----------
    handle_pts = [(0, -0.50, 1.38), (0, -0.86, 1.30), (0, -1.04, 0.96),
                  (0, -1.02, 0.60), (0, -0.82, 0.34), (0, -0.58, 0.28)]
    parts.append(tube_mesh("Handle", handle_pts, (0.085, 0.075), M["Accent"],
                           radial_segments=10, taper=True))
    parts.append(add_sphere("HandleMountTop", 0.13, mat=M["Accent"], loc=(0, -0.52, 1.38),
                            scale=(1, 0.8, 1), smooth=False))
    parts.append(add_sphere("HandleMountBottom", 0.13, mat=M["Accent"], loc=(0, -0.58, 0.30),
                            scale=(1, 0.8, 1), smooth=False))
    # glow crest gem on the front rim band (tier glow signature, visible in-hand)
    parts.append(add_sphere("CrestGem", 0.075, mat=M["Glow"], loc=(0, 0.585, 1.36), smooth=True))

    # --- Water gauge sight-glass on the front-left of the tank --------------
    parts.append(add_cylinder("WaterGaugeWater", radius=0.045, depth=0.34, vertices=10,
                              mat=M["Glow"], loc=(-0.40, 0.50, 0.80), rot=(math.radians(18), 0, 0)))
    parts.append(add_cylinder("WaterGaugeGlass", radius=0.072, depth=0.56, vertices=10,
                              mat=M["Glass"], loc=(-0.40, 0.50, 0.85), rot=(math.radians(18), 0, 0)))
    parts.append(add_cylinder("GaugeCapTop", radius=0.09, depth=0.06, vertices=10,
                              mat=M["Accent"], loc=(-0.40, 0.585, 1.12), rot=(math.radians(18), 0, 0)))
    parts.append(add_cylinder("GaugeCapBottom", radius=0.09, depth=0.06, vertices=10,
                              mat=M["Accent"], loc=(-0.40, 0.415, 0.58), rot=(math.radians(18), 0, 0)))

    # --- Gold leaf-vine emblems on both side faces (reference signature) ----
    def leaf_emblem(side):  # side = +1 (+X) or -1 (-X)
        objs = []
        # curved stem following the taper
        stem_pts = [(side * 0.615, 0, 0.45), (side * 0.645, 0, 0.75),
                    (side * 0.615, 0, 1.05), (side * 0.575, 0, 1.28)]
        objs.append(tube_mesh("EmblemStem", stem_pts, 0.028, M["Accent"], radial_segments=6))
        leaf_specs = [  # (z, y_offset, tilt_deg, size) — slim pointed pairs
            (0.55, 0.08, 42, 0.16), (0.70, -0.09, -42, 0.175), (0.87, 0.09, 42, 0.175),
            (1.03, -0.08, -42, 0.155), (1.18, 0.05, 28, 0.14),
        ]
        for (z, yo, tilt, s) in leaf_specs:
            x = side * (0.635 - 0.07 * (z - 0.45))
            leaf = add_sphere("EmblemLeaf", s, mat=M["Accent"], loc=(x, yo, z),
                              scale=(0.18, 0.40, 1.35),
                              rot=(math.radians(tilt), 0, math.radians(90 - tilt)), smooth=False)
            objs.append(leaf)
        return merge_objects(objs, "LeafEmblem_R" if side > 0 else "LeafEmblem_L")

    parts.append(leaf_emblem(+1))
    parts.append(leaf_emblem(-1))

    # --- Centre on XZ (Blender Y), ground at Z=0, then parent to root -------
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
    print(f"[watering_can] style={style['name']} parts={len(parts)} "
          f"blender_dims(X,Y,Z)=({dims.x:.2f},{dims.y:.2f},{dims.z:.2f}) offset={tuple(round(v,3) for v in offset)}")
    return root


def export_glb(root, filepath: Path):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in scene_objects():
        ob.select_set(True)
    bpy.context.view_layer.objects.active = root
    kwargs = dict(filepath=str(filepath), export_format='GLB')
    try:
        bpy.ops.export_scene.gltf(**kwargs, export_apply=True)
    except TypeError:
        bpy.ops.export_scene.gltf(**kwargs)
    print(f"[watering_can] exported -> {filepath} ({filepath.stat().st_size/1024:.1f} KB)")


def scene_objects():
    return list(bpy.context.scene.objects)


def main():
    tier_env = os.environ.get("WATERING_CAN_TIER", "").strip()
    export_variants = os.environ.get("WATERING_CAN_EXPORT_VARIANTS", "") in ("1", "true", "True")

    if tier_env:
        tier = int(tier_env)
        style = RANK_STYLES.get(tier)
        if style is None:
            print(f"Unknown tier {tier}; available: {sorted(RANK_STYLES)}", file=sys.stderr)
            sys.exit(2)
        root = build_can(style)
        export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}.glb")
        return

    root = build_can(SIGNATURE_STYLE)
    export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}.glb")

    if export_variants:
        for tier, style in sorted(RANK_STYLES.items()):
            root = build_can(style)
            export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}_T{tier}_{style['name']}.glb")


if __name__ == "__main__":
    main()
