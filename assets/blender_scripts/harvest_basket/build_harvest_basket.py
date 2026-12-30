#!/usr/bin/env python3
"""
Co-Op Sky Greenhouse — Item #3: Harvest Basket (Tool_HarvestBasket)
===================================================================
Procedural bpy basket following the approved reference art (rectangular
hand-woven basket: two-tone weave body, rolled rim, brass corner
brackets, braided arch handle with ivy vine, glow crest gem).

One clean base mesh. Tier variants are material swaps on the
Primary / Accent / Glow slots (Trim brass + ivy greens stay constant),
using the game's RANK_STYLES values (ToolManager.server.luau).

Run headless:
    assets/blender_scripts/run_headless.sh assets/blender_scripts/harvest_basket/build_harvest_basket.py
    HARVEST_BASKET_TIER=7 ...   # single style -> Tool_HarvestBasket.glb
    HARVEST_BASKET_EXPORT_VARIANTS=1 ...  # base + T1/T7/T21/T25

Roblox wiring: Import 3D -> rename Model `Tool_HarvestBasket` ->
ReplicatedStorage/CustomAssets. `ToolManager.tryBuildCustomTool(
"HarvestBasket", "HarvestBasket", ...)` -> AssetLoader.TrySpawnModel(
"Tool_HarvestBasket", AssetIds.Tools.HarvestBasket) auto-equips it.
The arch `Handle` tube is the grip node (ToolManager renames/finds it).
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
ASSET_NAME = "Tool_HarvestBasket"

RANK_STYLES = {
    1:  {"name": "Wood",      "primary": (134, 92, 54),   "accent": (178, 128, 76),  "glow": (120, 210, 255), "rough": 0.85, "metal": 0.05},
    7:  {"name": "Gold",      "primary": (232, 184, 58),  "accent": (255, 228, 128), "glow": (255, 216, 92),  "rough": 0.30, "metal": 0.95},
    21: {"name": "Celestial", "primary": (228, 206, 128), "accent": (148, 238, 255), "glow": (168, 246, 255), "rough": 0.28, "metal": 0.90},
    25: {"name": "Omega",     "primary": (255, 214, 88),  "accent": (255, 252, 238), "glow": (128, 252, 255), "rough": 0.18, "metal": 1.00},
}
SIGNATURE_STYLE = {
    "name": "Signature Wicker",
    "primary": (186, 134, 74),   # light wicker body (reference)
    "accent": (116, 78, 38),     # dark weave / bands / rim / handle
    "glow": (120, 210, 255),
    "rough": 0.85, "metal": 0.0,
}
TRIM_BRASS = (212, 168, 74)      # constant brass fittings, all tiers
LEAF = (68, 156, 84)
LEAF_DARK = (44, 114, 62)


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
              major_segments=10, minor_segments=5):
    bpy.ops.mesh.primitive_torus_add(major_radius=major_radius, minor_radius=minor_radius,
                                     major_segments=major_segments, minor_segments=minor_segments,
                                     location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign(obj, mat)
    return obj


def tube_mesh(name, points, radius, mat, radial_segments=8, closed=False):
    pts = [Vector(p) for p in points]
    verts, faces, rings = [], [], []
    n = len(pts)
    for i, p in enumerate(pts):
        if closed:
            tangent = (pts[(i + 1) % n] - pts[(i - 1) % n]).normalized()
        elif i == 0:
            tangent = (pts[1] - pts[0]).normalized()
        elif i == n - 1:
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
    seg_count = n if closed else n - 1
    for i in range(seg_count):
        i2 = (i + 1) % n
        for j in range(radial_segments):
            j2 = (j + 1) % radial_segments
            faces.append((rings[i][j], rings[i][j2], rings[i2][j2], rings[i2][j]))
    if not closed:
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


def rounded_rect_points(w, d, r, corner_seg=4):
    """CCW perimeter points (seen from +Z) of a rounded rectangle centred at origin."""
    hw, hd = w / 2, d / 2
    pts = []
    corners = [(hw - r, hd - r, 0), (-(hw - r), hd - r, 90),
               (-(hw - r), -(hd - r), 180), (hw - r, -(hd - r), 270)]
    for (cx, cy, start) in corners:
        for i in range(corner_seg + 1):
            a = math.radians(start + 90 * i / corner_seg)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def ring_mesh(name, levels, mat):
    """levels: list of (ring_points_xy, z). First/last may be a single centre point via fan flags."""
    verts, faces = [], []
    ring_start = []
    for (pts, z) in levels:
        ring_start.append(len(verts))
        for (x, y) in pts:
            verts.append((x, y, z))
    n = len(levels[0][0])
    for li in range(len(levels) - 1):
        a, b = ring_start[li], ring_start[li + 1]
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((a + j, a + j2, b + j2, b + j))
    # bottom fan (normal down) + inner floor fan (normal up)
    bc = len(verts); verts.append((0, 0, levels[0][1] - 0.04))
    a = ring_start[0]
    for j in range(n):
        faces.append((bc, a + j, a + (j + 1) % n))
    tc = len(verts); verts.append((0, 0, levels[-1][1] + 0.02))
    a = ring_start[-1]
    for j in range(n):
        faces.append((tc, a + (j + 1) % n, a + j))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    assign(obj, mat)
    return shade(obj, False)


def make_leaf(name, length=0.34, width=0.11, thickness=0.03, curl=0.3, mat=None):
    sections = [(0.0, 0.0), (0.35, 1.0), (0.75, 0.72), (1.0, 0.0)]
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
    yaw = math.radians(yaw_deg)
    pitch = math.radians(pitch_deg)
    fwd = Vector((math.cos(yaw) * math.cos(pitch), math.sin(yaw) * math.cos(pitch), -math.sin(pitch)))
    up = Vector((0, 0, 1))
    if abs(fwd.dot(up)) > 0.95:
        up = Vector((1, 0, 0))
    zax = (up - fwd * up.dot(fwd)).normalized()
    yax = zax.cross(fwd).normalized()
    m = Matrix((fwd, yax, zax)).transposed().to_4x4()
    m.translation = Vector(pos)
    leaf.matrix_world = m
    return leaf


def look_rotation(direction):
    return Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized())


# ---------------------------------------------------------------------------
def build_basket(style):
    clean_scene()
    rough = style.get("rough", 0.5)
    metal = style.get("metal", 0.2)
    is_wood = style["name"] == "Wood"
    acc_metal = 0.25 if is_wood else style.get("metal", 0.5)
    acc_rough = 0.65 if is_wood else 0.35
    M = {
        "Primary": make_material("Primary", style["primary"], metallic=metal, roughness=rough),
        "Accent": make_material("Accent", style["accent"], metallic=acc_metal, roughness=acc_rough),
        "Glow": make_material("Glow", style["glow"], metallic=0.0, roughness=0.25,
                              emission_rgb=style["glow"], emission_strength=1.1),
        "Trim": make_material("Trim", TRIM_BRASS, metallic=0.9, roughness=0.3),
        "Leaf": make_material("Leaf", LEAF, roughness=0.75),
        "LeafDark": make_material("LeafDark", LEAF_DARK, roughness=0.85),
    }
    parts = []

    def w_at(z):
        return 1.86 + max(0.0, min(1.0, (z - 0.10) / 0.88)) * 0.34

    def d_at(z):
        return 1.22 + max(0.0, min(1.0, (z - 0.10) / 0.88)) * 0.28

    # --- woven body core (open-top rounded-rectangle frustum) --------------
    levels = [
        (rounded_rect_points(1.86, 1.22, 0.16), 0.10),
        (rounded_rect_points(2.02, 1.34, 0.18), 0.38),
        (rounded_rect_points(2.14, 1.44, 0.20), 0.68),
        (rounded_rect_points(2.20, 1.50, 0.22), 0.98),   # outer top
        (rounded_rect_points(2.06, 1.36, 0.20), 1.06),   # rim roll
        (rounded_rect_points(1.92, 1.24, 0.18), 0.66),   # inner wall
        (rounded_rect_points(1.78, 1.12, 0.16), 0.36),   # inner floor edge
    ]
    parts.append(ring_mesh("BasketBody", levels, M["Primary"]))

    # --- weave: horizontal bands + vertical stakes + rolled rim ------------
    weave = []
    for zc in (0.26, 0.50, 0.74):
        band_levels = [
            (rounded_rect_points(w_at(zc - 0.065) + 0.035, d_at(zc - 0.065) + 0.035, 0.20), zc - 0.065),
            (rounded_rect_points(w_at(zc + 0.065) + 0.035, d_at(zc + 0.065) + 0.035, 0.20), zc + 0.065),
        ]
        # open strip (no fans): build via ring_mesh minus fans is complex; use tube-less strip faces
        verts, faces = [], []
        starts = []
        for (pts, z) in band_levels:
            starts.append(len(verts))
            for (x, y) in pts:
                verts.append((x, y, z))
        n = len(band_levels[0][0])
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((starts[0] + j, starts[0] + j2, starts[1] + j2, starts[1] + j))
        mesh = bpy.data.meshes.new("BandMesh")
        mesh.from_pydata(verts, [], faces)
        mesh.update()
        band = bpy.data.objects.new("WeaveBand", mesh)
        bpy.context.collection.objects.link(band)
        assign(band, M["Accent"])
        weave.append(shade(band, False))
    # vertical stakes (front/back get X-rotation lean, sides get Y-rotation lean)
    lean = math.radians(9)
    for sx in (-0.84, -0.56, -0.28, 0.0, 0.28, 0.56, 0.84):
        weave.append(add_box("StakeF", (0.11, 0.05, 0.92), M["Accent"], (sx, d_at(0.52) / 2 + 0.012, 0.52),
                             rot=(-lean, 0, 0)))
        weave.append(add_box("StakeB", (0.11, 0.05, 0.92), M["Accent"], (sx, -d_at(0.52) / 2 - 0.012, 0.52),
                             rot=(lean, 0, 0)))
    for sy in (-0.45, -0.15, 0.15, 0.45):
        weave.append(add_box("StakeR", (0.05, 0.11, 0.92), M["Accent"], (w_at(0.52) / 2 + 0.012, sy, 0.52),
                             rot=(0, lean, 0)))
        weave.append(add_box("StakeL", (0.05, 0.11, 0.92), M["Accent"], (-w_at(0.52) / 2 - 0.012, sy, 0.52),
                             rot=(0, -lean, 0)))
    # rolled rim tube along the top perimeter
    rim_pts = [(x, y, 1.04) for (x, y) in rounded_rect_points(2.14, 1.44, 0.21)]
    weave.append(tube_mesh("Rim", rim_pts, 0.075, M["Accent"], radial_segments=6, closed=True))
    parts.append(merge_objects(weave, "BasketWeave"))

    # --- brass corner brackets, feet, rivets, handle mounts -----------------
    trim = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            diag_yaw = math.atan2(-sx, sy)  # plate normal -> diagonal outward (sx, sy)
            # top corner bracket: front + side + diagonal plates hugging the corner
            trim.append(add_box("BracketFront", (0.36, 0.06, 0.30), M["Trim"], (sx * 0.94, sy * 0.735, 0.90)))
            trim.append(add_box("BracketSide", (0.06, 0.36, 0.30), M["Trim"], (sx * 1.085, sy * 0.58, 0.90)))
            trim.append(add_box("BracketDiag", (0.30, 0.06, 0.30), M["Trim"], (sx * 1.07, sy * 0.70, 0.90),
                                rot=(0, 0, diag_yaw)))
            # bottom corner foot plates
            trim.append(add_box("FootFront", (0.32, 0.06, 0.20), M["Trim"], (sx * 0.76, sy * 0.615, 0.16)))
            trim.append(add_box("FootSide", (0.06, 0.32, 0.20), M["Trim"], (sx * 0.935, sy * 0.47, 0.16)))
            trim.append(add_box("FootDiag", (0.26, 0.06, 0.20), M["Trim"], (sx * 0.92, sy * 0.60, 0.16),
                                rot=(0, 0, diag_yaw)))
            trim.append(add_uv_sphere("BracketRivet", 0.038, M["Trim"],
                                      (sx * 1.13, sy * 0.76, 0.90), segments=6, rings=4))
    for sx in (-1, 1):
        trim.append(add_uv_sphere("HandleMount", 0.12, M["Trim"], (sx * 1.03, 0, 0.98), scale=(1, 1, 0.8)))
    parts.append(merge_objects(trim, "BrassTrim"))

    # --- braided arch handle (Handle = grip node) ----------------------------
    arc_pts = []
    for k in range(13):
        a = math.radians(180 - k * 15)  # from -X rim up over to +X rim
        arc_pts.append((math.cos(a) * 1.03, 0, 0.98 + math.sin(a) * 1.12))
    parts.append(tube_mesh("Handle", arc_pts, 0.082, M["Accent"], radial_segments=8))
    wraps = []
    for k in range(1, 12):
        a = math.radians(180 - k * 15)
        centre = Vector((math.cos(a) * 1.03, 0, 0.98 + math.sin(a) * 1.12))
        tangent = Vector((-math.sin(a), 0, math.cos(a) * 1.12)).normalized()
        w = add_torus("HandleWrap", major_radius=0.082, minor_radius=0.028, mat=M["Primary"],
                      loc=tuple(centre), major_segments=8, minor_segments=5)
        w.rotation_mode = 'QUATERNION'
        w.rotation_quaternion = look_rotation(tangent)
        wraps.append(w)
    parts.append(merge_objects(wraps, "HandleWrap"))

    # --- ivy vine spiralling the handle + leaves -----------------------------
    vine_pts = []
    steps = 26
    for i in range(steps + 1):
        t = i / steps
        a = math.radians(172 - t * 164)
        centre = Vector((math.cos(a) * 1.03, 0, 0.98 + math.sin(a) * 1.12))
        radial = Vector((math.cos(a), 0, math.sin(a)))
        off = radial * (0.105 * math.cos(t * math.pi * 5)) + Vector((0, 1, 0)) * (0.105 * math.sin(t * math.pi * 5))
        vine_pts.append(tuple(centre + off))
    parts.append(tube_mesh("IvyVine", vine_pts, 0.024, M["LeafDark"], radial_segments=5))
    ivy_leaves = []
    leaf_specs = [(38, 10, -35), (72, 80, -45), (115, 170, -40), (150, 190, -30)]
    for i, (adeg, yaw, pitch) in enumerate(leaf_specs):
        a = math.radians(adeg)
        pos = Vector((math.cos(a) * 1.03, 0, 0.98 + math.sin(a) * 1.12)) + Vector((math.cos(a) * 0.07, 0.04, math.sin(a) * 0.07))
        leaf = make_leaf(f"IvyLeaf{i}", length=0.27, width=0.09, thickness=0.025, curl=0.3, mat=M["Leaf"])
        place_leaf(leaf, tuple(pos), yaw, pitch)
        ivy_leaves.append(leaf)
    parts.append(merge_objects(ivy_leaves, "IvyLeaves"))

    # --- glow crest gem on the front weave ------------------------------------
    parts.append(add_uv_sphere("CrestGem", 0.07, M["Glow"], (0, d_at(0.62) / 2 - 0.01, 0.62),
                               segments=8, rings=6, smooth=True))

    # --- centre + ground + root ------------------------------------------------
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
    tier_env = os.environ.get("HARVEST_BASKET_TIER", "").strip()
    export_variants = os.environ.get("HARVEST_BASKET_EXPORT_VARIANTS", "") in ("1", "true", "True")
    if tier_env:
        tier = int(tier_env)
        style = RANK_STYLES.get(tier)
        if style is None:
            print(f"Unknown tier {tier}; available: {sorted(RANK_STYLES)}", file=sys.stderr)
            sys.exit(2)
        root = build_basket(style)
        export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}.glb")
        return
    root = build_basket(SIGNATURE_STYLE)
    export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}.glb")
    if export_variants:
        for tier, style in sorted(RANK_STYLES.items()):
            root = build_basket(style)
            export_glb(root, EXPORTS_DIR / f"{ASSET_NAME}_T{tier}_{style['name']}.glb")


if __name__ == "__main__":
    main()
