#!/usr/bin/env python3
"""Create two stylized 3D Tool OBJ+MTL kits (zero dependencies):
  1. Golden_Watering_Can.obj  (amphora vessel, curved gooseneck spout, sprinkler rose, crest)
  2. Crystal_Sky_Pickaxe.obj  (crystal dual-pick head, glowing core, carved shaft & pommel)

Units match Roblox studs (1 unit = 1 stud, Handle centered near origin, +Y up).
Packaged as Studio-ready ZIPs for Import 3D / ReplicatedStorage.CustomAssets.
"""
from __future__ import annotations
import math
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_norm(v):
    m = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]) or 1.0
    return (v[0] / m, v[1] / m, v[2] / m)


def v_scale(v, s):
    return (v[0] * s, v[1] * s, v[2] * s)


class ToolMesh:
    def __init__(self, name: str, materials: dict[str, tuple[tuple[float, float, float], float, float, float, tuple[float, float, float] | None]]):
        self.name = name
        self.materials = materials
        self.vertices: list[tuple[float, float, float]] = []
        self.faces: list[tuple[tuple[int, ...], str]] = []

    def add_tri(self, i0: int, i1: int, i2: int, material: str):
        self.faces.append(((i0, i1, i2), material))

    def add_quad(self, i0: int, i1: int, i2: int, i3: int, material: str):
        self.faces.append(((i0, i1, i2), material))
        self.faces.append(((i0, i2, i3), material))

    def add_loft(self, rings, sides: int, material: str, cap_start: bool = True, cap_end: bool = True):
        """Loft across (center, tangent, rx, ry, roll) spine rings."""
        ring_indices: list[list[int]] = []
        for center, tangent, rx, ry, roll in rings:
            d = v_norm(tangent)
            ref = (0.0, 1.0, 0.0) if abs(d[1]) < 0.92 else (0.0, 0.0, 1.0)
            u0 = v_norm(v_cross(d, ref))
            v0 = v_norm(v_cross(u0, d))
            cr, sr = math.cos(roll), math.sin(roll)
            u = v_add(v_scale(u0, cr), v_scale(v0, sr))
            v = v_add(v_scale(v0, cr), v_scale(u0, -sr))
            row = []
            for s in range(sides):
                a = (s / sides) * math.pi * 2.0
                pt = v_add(center, v_add(v_scale(u, math.cos(a) * rx), v_scale(v, math.sin(a) * ry)))
                self.vertices.append(pt)
                row.append(len(self.vertices) - 1)
            ring_indices.append(row)

        for r in range(len(ring_indices) - 1):
            r0, r1 = ring_indices[r], ring_indices[r + 1]
            for s in range(sides):
                ns = (s + 1) % sides
                self.add_quad(r0[s], r0[ns], r1[ns], r1[s], material)

        if cap_start and ring_indices:
            self.vertices.append(rings[0][0])
            ci0 = len(self.vertices) - 1
            for s in range(sides):
                ns = (s + 1) % sides
                self.add_tri(ci0, ring_indices[0][ns], ring_indices[0][s], material)
        if cap_end and ring_indices:
            self.vertices.append(rings[-1][0])
            ci1 = len(self.vertices) - 1
            for s in range(sides):
                ns = (s + 1) % sides
                self.add_tri(ci1, ring_indices[-1][s], ring_indices[-1][ns], material)

    def add_lathe(self, axis_center, axis_dir, profile: list[tuple[float, float]], segs: int, material: str):
        """Revolve (axial_pos, radius) profile smoothly around axis_dir."""
        d = v_norm(axis_dir)
        ref = (0.0, 0.0, 1.0) if abs(d[2]) < 0.92 else (1.0, 0.0, 0.0)
        u = v_norm(v_cross(d, ref))
        v = v_norm(v_cross(u, d))
        rings = []
        for h, rad in profile:
            row = []
            c = v_add(axis_center, v_scale(d, h))
            for s in range(segs):
                a = (s / segs) * math.pi * 2.0
                pt = v_add(c, v_add(v_scale(u, math.cos(a) * rad), v_scale(v, math.sin(a) * rad)))
                self.vertices.append(pt)
                row.append(len(self.vertices) - 1)
            rings.append(row)

        for r in range(len(rings) - 1):
            r0, r1 = rings[r], rings[r + 1]
            for s in range(segs):
                ns = (s + 1) % segs
                self.add_quad(r0[s], r0[ns], r1[ns], r1[s], material)

        # Bottom & top caps
        self.vertices.append(v_add(axis_center, v_scale(d, profile[0][0])))
        cb = len(self.vertices) - 1
        for s in range(segs):
            ns = (s + 1) % segs
            self.add_tri(cb, rings[0][ns], rings[0][s], material)
        self.vertices.append(v_add(axis_center, v_scale(d, profile[-1][0])))
        ct = len(self.vertices) - 1
        for s in range(segs):
            ns = (s + 1) % segs
            self.add_tri(ct, rings[-1][s], rings[-1][ns], material)

    def add_ellipsoid(self, center, rx, ry, rz, yaw=0.0, pitch=0.0, roll=0.0, segs=12, rings=8, material="gold_trim"):
        cy, sy = math.cos(yaw), math.sin(yaw)
        cp, sp = math.cos(pitch), math.sin(pitch)
        cr, sr = math.cos(roll), math.sin(roll)

        def rot(p):
            x, y, z = p
            x1, y1, z1 = x * cr - y * sr, x * sr + y * cr, z
            x2, y2, z2 = x1, y1 * cp - z1 * sp, y1 * sp + z1 * cp
            x3, y3, z3 = x2 * cy + z2 * sy, y2, -x2 * sy + z2 * cy
            return (center[0] + x3, center[1] + y3, center[2] + z3)

        grid = []
        for r in range(rings + 1):
            phi = (r / rings) * math.pi
            row = []
            for s in range(segs):
                th = (s / segs) * math.pi * 2.0
                px = math.sin(phi) * math.cos(th) * rx
                py = math.cos(phi) * ry
                pz = math.sin(phi) * math.sin(th) * rz
                self.vertices.append(rot((px, py, pz)))
                row.append(len(self.vertices) - 1)
            grid.append(row)

        for r in range(rings):
            for s in range(segs):
                ns = (s + 1) % segs
                a, b, c, d = grid[r][s], grid[r][ns], grid[r + 1][ns], grid[r + 1][s]
                if r > 0:
                    self.add_tri(a, b, c, material)
                if r < rings - 1:
                    self.add_tri(a, c, d, material)

    def add_crystal_prism(self, base_pt, tip_pt, w_side, w_depth, material):
        """Crisp 6-sided faceted crystal shard."""
        d = v_norm(v_sub(tip_pt, base_pt))
        up = (0.0, 1.0, 0.0) if abs(d[1]) < 0.92 else (0.0, 0.0, 1.0)
        u = v_norm(v_cross(d, up))
        v = v_norm(v_cross(u, d))
        mid = v_add(base_pt, v_scale(v_sub(tip_pt, base_pt), 0.72))

        base_ring, mid_ring = [], []
        for s in range(6):
            a = (s / 6.0) * math.pi * 2.0
            ca, sa = math.cos(a), math.sin(a)
            off_b = v_add(v_scale(u, ca * w_side * 0.85), v_scale(v, sa * w_depth * 0.85))
            off_m = v_add(v_scale(u, ca * w_side), v_scale(v, sa * w_depth))
            self.vertices.append(v_add(base_pt, off_b))
            base_ring.append(len(self.vertices) - 1)
            self.vertices.append(v_add(mid, off_m))
            mid_ring.append(len(self.vertices) - 1)

        self.vertices.append(base_pt)
        cb = len(self.vertices) - 1
        self.vertices.append(tip_pt)
        ct = len(self.vertices) - 1

        for s in range(6):
            ns = (s + 1) % 6
            self.add_tri(cb, base_ring[ns], base_ring[s], material)
            self.add_quad(base_ring[s], base_ring[ns], mid_ring[ns], mid_ring[s], material)
            self.add_tri(mid_ring[s], mid_ring[ns], ct, material)

    def write(self, path: Path):
        mtl = path.with_suffix(".mtl")
        with mtl.open("w", encoding="utf-8") as f:
            f.write(f"# {self.name} PBR materials (GameConfig.Palette aligned)\n")
            for name, (rgb, metallic, roughness, alpha, ke) in self.materials.items():
                f.write(f"newmtl {name}\n")
                f.write(f"Kd {rgb[0]:.5f} {rgb[1]:.5f} {rgb[2]:.5f}\n")
                spec = max(0.08, metallic)
                f.write(f"Ks {spec:.4f} {spec:.4f} {spec:.4f}\n")
                f.write(f"Ns {max(10.0, (1.0 - roughness) * 115.0):.2f}\n")
                f.write(f"d {alpha:.3f}\n")
                if ke is not None:
                    f.write(f"Ke {ke[0]:.5f} {ke[1]:.5f} {ke[2]:.5f}\n")
                f.write("illum 2\n\n")

        tri_count = 0
        with path.open("w", encoding="utf-8") as f:
            f.write(f"mtllib {mtl.name}\no {self.name}\nvt 0.5 0.5\n")
            for v in self.vertices:
                f.write(f"v {v[0]:.6f} {v[1]:.6f} {v[2]:.6f}\n")
            active = None
            for face, mat in self.faces:
                if mat != active:
                    f.write(f"usemtl {mat}\n")
                    active = mat
                f.write("f " + " ".join(f"{idx + 1}/1" for idx in face) + "\n")
                tri_count += len(face) - 2
        print(f"{path.name}: {len(self.vertices)} vertices, {tri_count} triangles, {path.stat().st_size:,} bytes")
        return tri_count


def build_golden_watering_can() -> ToolMesh:
    mats = {
        "warm_gold":    ((0.839, 0.659, 0.306), 0.85, 0.22, 1.0, None),             # #D6A84E
        "burnish_iron": ((0.161, 0.212, 0.180), 0.72, 0.34, 1.0, None),             # #29362E
        "leaf_enamel":  ((0.306, 0.659, 0.365), 0.25, 0.32, 1.0, None),             # #4EA85D
        "aqua_glow":    ((0.463, 0.878, 1.000), 0.12, 0.14, 0.92, (0.38, 0.78, 0.95)), # #76E0FF
        "walnut_grip":  ((0.420, 0.270, 0.165), 0.08, 0.62, 1.0, None),             # #6B452A
    }
    mesh = ToolMesh("Golden_Watering_Can", mats)

    # 1. Amphora Tank Vessel (lathed silhouette centered at (0, -0.15, -0.78))
    vessel_center = (0.0, -0.15, -0.78)
    vessel_profile = [
        (-0.74, 0.36),
        (-0.68, 0.48),
        (-0.46, 0.57),
        (-0.14, 0.60),
        (0.22, 0.55),
        (0.46, 0.44),
        (0.56, 0.38),
        (0.64, 0.45),  # flared amphora lip
        (0.68, 0.36),
    ]
    mesh.add_lathe(vessel_center, (0.0, 1.0, 0.0), vessel_profile, segs=20, material="warm_gold")

    # Dark wrought-iron decorative hoops & upper collar (proud of gold shell)
    for y_band, r_band in ((-0.52, 0.585), (0.36, 0.535), (0.58, 0.445)):
        mesh.add_lathe((0.0, y_band, -0.78), (0.0, 1.0, 0.0),
                       [(-0.048, r_band), (0.0, r_band + 0.035), (0.048, r_band)], segs=20, material="burnish_iron")

    # 2. Twin Glowing Crystal Water-Level Gauges with Gold Frame + Leaf Crest Medallion
    for sx in (-1.0, 1.0):
        mesh.add_ellipsoid((sx * 0.55, -0.10, -0.78), 0.10, 0.34, 0.19, segs=10, rings=6, material="burnish_iron")
        mesh.add_ellipsoid((sx * 0.57, -0.10, -0.78), 0.095, 0.29, 0.15, segs=10, rings=6, material="aqua_glow")
        mesh.add_ellipsoid((sx * 0.56, 0.19, -0.56), 0.06, 0.10, 0.14, pitch=0.35, segs=8, rings=5, material="leaf_enamel")

    # 3. Swept Ergonomic Rear/Top Handle Loop (wide clearance from body, Handle centered near z=0.14)
    handle_pts = [
        (0.0, -0.52, -0.26),
        (0.0, -0.44, 0.04),
        (0.0, -0.20, 0.20),
        (0.0, 0.08, 0.22),
        (0.0, 0.38, 0.14),
        (0.0, 0.62, -0.08),
        (0.0, 0.68, -0.34),
        (0.0, 0.54, -0.56),
    ]
    handle_rings = []
    for idx, pt in enumerate(handle_pts):
        p_prev = handle_pts[max(0, idx - 1)]
        p_next = handle_pts[min(len(handle_pts) - 1, idx + 1)]
        tang = v_sub(p_next, p_prev)
        rad = 0.095 if 1 <= idx <= 5 else 0.085
        handle_rings.append((pt, tang, rad, rad * 1.12, 0.0))
    mesh.add_loft(handle_rings, sides=10, material="walnut_grip")

    # 4. Graceful Curved Gooseneck Spout (-Z forward)
    spout_pts = [
        (0.0, -0.44, -1.24),
        (0.0, -0.26, -1.56),
        (0.0, 0.02, -1.86),
        (0.0, 0.32, -2.08),
        (0.0, 0.52, -2.24),
    ]
    spout_rads = (0.16, 0.135, 0.115, 0.10, 0.095)
    spout_rings = []
    for idx, pt in enumerate(spout_pts):
        p_prev = spout_pts[max(0, idx - 1)]
        p_next = spout_pts[min(len(spout_pts) - 1, idx + 1)]
        tang = v_sub(p_next, p_prev)
        r = spout_rads[idx]
        spout_rings.append((pt, tang, r, r, 0.0))
    mesh.add_loft(spout_rings, sides=12, material="warm_gold")

    # Sprinkler Rose Head (Brass Cone + Glowing Aqua Nozzle Face)
    rose_base = (0.0, 0.50, -2.22)
    rose_dir = v_norm((0.0, 0.55, -0.84))
    mesh.add_lathe(rose_base, rose_dir, [(0.0, 0.09), (0.16, 0.24), (0.20, 0.25)], segs=14, material="burnish_iron")
    mesh.add_lathe(rose_base, rose_dir, [(0.19, 0.23), (0.23, 0.14), (0.24, 0.04)], segs=14, material="aqua_glow")

    return mesh


def build_crystal_sky_pickaxe() -> ToolMesh:
    mats = {
        "sky_crystal": ((0.463, 0.878, 1.000), 0.22, 0.12, 0.94, (0.35, 0.82, 0.98)), # #76E0FF
        "violet_core": ((0.729, 0.384, 1.000), 0.18, 0.14, 1.00, (0.64, 0.32, 0.95)), # #BA62FF
        "warm_gold":   ((0.839, 0.659, 0.306), 0.86, 0.22, 1.00, None),               # #D6A84E
        "mithril":     ((0.675, 0.714, 0.745), 0.75, 0.28, 1.00, None),               # #ACB6BE
        "sky_oak":     ((0.460, 0.305, 0.190), 0.06, 0.65, 1.00, None),               # #754E30
    }
    mesh = ToolMesh("Crystal_Sky_Pickaxe", mats)

    # 1. Carved Shaft (Handle spans Y = -1.35 .. +1.35 around origin)
    shaft_profile = [
        (-1.38, 0.16),
        (-1.26, 0.125),
        (-0.45, 0.115),  # grip center
        (0.45, 0.118),
        (1.05, 0.138),
        (1.36, 0.165),
    ]
    mesh.add_lathe((0.0, 0.0, 0.0), (0.0, 1.0, 0.0), shaft_profile, segs=12, material="sky_oak")

    # Leather/Gold grip wraps & Pommel Jewel
    for y_wrap in (-0.36, 0.0, 0.36):
        mesh.add_lathe((0.0, y_wrap, 0.0), (0.0, 1.0, 0.0), [(-0.07, 0.128), (0.0, 0.136), (0.07, 0.128)], segs=12, material="warm_gold")
    mesh.add_ellipsoid((0.0, -1.48, 0.0), 0.21, 0.19, 0.21, segs=10, rings=6, material="warm_gold")
    mesh.add_crystal_prism((0.0, -1.62, 0.0), (0.0, -1.86, 0.0), 0.11, 0.11, "sky_crystal")

    # 2. Central Winged Socket Housing & Glowing Violet Core Gem
    mesh.add_ellipsoid((0.0, 1.32, 0.0), 0.26, 0.28, 0.42, segs=12, rings=8, material="warm_gold")
    for sx in (-1.0, 1.0):
        mesh.add_ellipsoid((sx * 0.24, 1.32, 0.0), 0.07, 0.16, 0.16, segs=10, rings=6, material="violet_core")
    mesh.add_crystal_prism((0.0, 1.54, 0.0), (0.0, 2.04, 0.0), 0.18, 0.16, "sky_crystal")

    # 3. Sweeping Curved Dual Crystal Pick Blades (-Z main spike, +Z twin counter-spike)
    # Main Curved Crystal Pick Blade (-Z) with integrated Mithril spine collar
    mesh.add_crystal_prism((0.0, 1.32, -0.32), (0.0, 0.90, -1.68), 0.15, 0.25, "sky_crystal")
    mesh.add_crystal_prism((0.0, 1.36, -0.30), (0.0, 1.18, -1.04), 0.13, 0.16, "mithril")
    # Secondary Counter Pick & Mithril Spine (+Z)
    mesh.add_crystal_prism((0.0, 1.32, 0.30), (0.0, 0.98, 1.26), 0.14, 0.22, "sky_crystal")
    mesh.add_crystal_prism((0.0, 1.36, 0.28), (0.0, 1.24, 0.86), 0.12, 0.14, "mithril")

    # Twin side crystal cheek collars
    for sz in (-1.0, 1.0):
        mesh.add_ellipsoid((0.0, 1.32, sz * 0.36), 0.27, 0.22, 0.09, segs=8, rings=5, material="warm_gold")

    return mesh


def build_celestial_sky_blade() -> ToolMesh:
    mats = {
        "celestial_steel": ((0.760, 0.840, 0.940), 0.88, 0.20, 1.00, None),               # polished starlight steel
        "star_blade_glow": ((0.463, 0.878, 1.000), 0.22, 0.12, 0.96, (0.36, 0.84, 0.99)), # #76E0FF
        "warm_gold":       ((0.839, 0.659, 0.306), 0.88, 0.22, 1.00, None),               # #D6A84E
        "violet_core":     ((0.729, 0.384, 1.000), 0.18, 0.14, 1.00, (0.66, 0.32, 0.96)), # #BA62FF
        "velvet_grip":     ((0.210, 0.145, 0.205), 0.08, 0.68, 1.00, None),               # dark royal grip
    }
    mesh = ToolMesh("Celestial_Sky_Blade", mats)

    # 1. Velvet Hilt & Gold Ribbed Pommel (Handle spans Y = -0.60 .. +0.55)
    mesh.add_lathe((0.0, 0.0, 0.0), (0.0, 1.0, 0.0), [
        (-0.62, 0.13), (-0.50, 0.105), (0.0, 0.115), (0.52, 0.108), (0.58, 0.14)
    ], segs=12, material="velvet_grip")
    for y_ring in (-0.28, 0.0, 0.28):
        mesh.add_lathe((0.0, y_ring, 0.0), (0.0, 1.0, 0.0),
                       [(-0.04, 0.118), (0.0, 0.128), (0.04, 0.118)], segs=12, material="warm_gold")
    mesh.add_ellipsoid((0.0, -0.70, 0.0), 0.21, 0.18, 0.21, segs=10, rings=6, material="warm_gold")
    mesh.add_crystal_prism((0.0, -0.82, 0.0), (0.0, -1.04, 0.0), 0.10, 0.10, "star_blade_glow")

    # 2. Swept Winged Crossguard + Starlight Core Jewel (centered at Y = 0.64)
    mesh.add_ellipsoid((0.0, 0.64, 0.0), 0.22, 0.18, 0.64, segs=12, rings=6, material="warm_gold")
    for sz in (-1.0, 1.0):
        # Sweeping flared angel-wing crossguard horns along Z
        wing_rings = [
            ((0.0, 0.64, sz * 0.42), (0.0, 0.35, sz * 0.90), 0.12, 0.14, 0.0),
            ((0.0, 0.80, sz * 0.78), (0.0, 0.48, sz * 0.82), 0.09, 0.11, 0.0),
            ((0.0, 1.04, sz * 1.08), (0.0, 0.60, sz * 0.70), 0.04, 0.05, 0.0),
        ]
        mesh.add_loft(wing_rings, sides=8, material="warm_gold")
        mesh.add_crystal_prism((0.0, 0.74, sz * 0.64), (0.0, 0.98, sz * 0.88), 0.06, 0.06, "star_blade_glow")
    for sx in (-1.0, 1.0):
        mesh.add_ellipsoid((sx * 0.19, 0.64, 0.0), 0.07, 0.14, 0.14, segs=10, rings=6, material="violet_core")

    # 3. Double-Edged Broad Tapered Celestial Blade + Glowing Energy Fuller (Y = 0.76 .. 4.35)
    # 4-vertex diamond cross-section rings lofted cleanly to spear tip
    blade_profile = [
        (0.74, 0.11, 0.33),
        (1.40, 0.10, 0.30),
        (2.40, 0.09, 0.26),
        (3.35, 0.07, 0.20),
        (3.75, 0.05, 0.14),
    ]
    blade_rings = []
    for y_pos, thick_x, width_z in blade_profile:
        row = []
        for vx, vz in ((thick_x, 0.0), (0.0, width_z), (-thick_x, 0.0), (0.0, -width_z)):
            mesh.vertices.append((vx, y_pos, vz))
            row.append(len(mesh.vertices) - 1)
        blade_rings.append(row)

    for r in range(len(blade_rings) - 1):
        r0, r1 = blade_rings[r], blade_rings[r + 1]
        for s in range(4):
            ns = (s + 1) % 4
            mesh.add_quad(r0[s], r0[ns], r1[ns], r1[s], "celestial_steel")

    # Sharp Spear Tip Apex
    mesh.vertices.append((0.0, 4.38, 0.0))
    tip_idx = len(mesh.vertices) - 1
    top_ring = blade_rings[-1]
    for s in range(4):
        ns = (s + 1) % 4
        mesh.add_tri(top_ring[s], top_ring[ns], tip_idx, "celestial_steel")

    # Glowing Starlight Energy Fuller running up center of blade
    mesh.add_crystal_prism((0.0, 0.82, 0.0), (0.0, 3.68, 0.0), 0.095, 0.10, "star_blade_glow")

    return mesh


def package_tool(mesh: ToolMesh, base_name: str, zip_name: str):
    obj_path = ROOT / f"{base_name}.obj"
    tris = mesh.write(obj_path)
    zip_path = ROOT / zip_name
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for fname in (f"{base_name}.obj", f"{base_name}.mtl", "MODEL_SPEC.md"):
            fp = ROOT / fname
            if fp.exists():
                zf.write(fp, arcname=fname)
    print(f"Packaged {zip_path.name} ({zip_path.stat().st_size:,} bytes), total {tris} triangles.")


def main():
    package_tool(build_golden_watering_can(), "Golden_Watering_Can", "Golden_Watering_Can_Studio_Import_Kit.zip")
    package_tool(build_crystal_sky_pickaxe(), "Crystal_Sky_Pickaxe", "Crystal_Sky_Pickaxe_Studio_Import_Kit.zip")
    package_tool(build_celestial_sky_blade(), "Celestial_Sky_Blade", "Celestial_Sky_Blade_Studio_Import_Kit.zip")


if __name__ == "__main__":
    main()
