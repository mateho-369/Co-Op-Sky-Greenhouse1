#!/usr/bin/env python3
"""Create a stylized, cinema-grade Crimson Sky Dragon OBJ+MTL kit (zero dependencies).

Units match Roblox studs (1 unit = 1 stud, facing -Z forward, +Y up).
Packaged for direct drag-and-drop import into Roblox Studio (3D Importer / Asset Manager)
or further PBR detailing in Blender.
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


class DragonMesh:
    def __init__(self, name: str, materials: dict[str, tuple[tuple[float, float, float], float, float, float]]):
        self.name = name
        self.materials = materials
        self.vertices: list[tuple[float, float, float]] = []
        self.uvs: list[tuple[float, float]] = [(0.5, 0.5)]
        self.faces: list[tuple[tuple[int, ...], str]] = []

    def add_uv(self, u: float, v: float) -> int:
        self.uvs.append((u, v))
        return len(self.uvs) - 1

    def add_tri(self, i0: int, i1: int, i2: int, material: str):
        self.faces.append(((i0, i1, i2), material))

    def add_quad(self, i0: int, i1: int, i2: int, i3: int, material: str):
        self.faces.append(((i0, i1, i2), material))
        self.faces.append(((i0, i2, i3), material))

    def add_loft(self, rings: list[tuple[tuple[float, float, float], tuple[float, float, float], float, float, float]], sides: int, material: str, cap_ends: bool = True):
        """Lofts smoothly across spine rings: (center, tangent, rx, ry, roll)."""
        ring_indices: list[list[int]] = []
        for center, tangent, rx, ry, roll in rings:
            d = v_norm(tangent)
            ref = (0.0, 1.0, 0.0) if abs(d[1]) < 0.92 else (0.0, 0.0, 1.0)
            u0 = v_norm(v_cross(d, ref))
            v0 = v_norm(v_cross(u0, d))
            cr, sr = math.cos(roll), math.sin(roll)
            u = v_add(v_scale(u0, cr), v_scale(v0, sr))
            v = v_add(v_scale(v0, cr), v_scale(u0, -sr))
            idx_row = []
            for s in range(sides):
                a = (s / sides) * math.pi * 2.0
                px = math.cos(a) * rx
                py = math.sin(a) * ry
                pt = v_add(center, v_add(v_scale(u, px), v_scale(v, py)))
                self.vertices.append(pt)
                idx_row.append(len(self.vertices) - 1)
            ring_indices.append(idx_row)

        for r in range(len(ring_indices) - 1):
            r0 = ring_indices[r]
            r1 = ring_indices[r + 1]
            for s in range(sides):
                ns = (s + 1) % sides
                self.add_quad(r0[s], r0[ns], r1[ns], r1[s], material)

        if cap_ends and len(ring_indices) >= 2:
            # Cap start
            c0 = rings[0][0]
            self.vertices.append(c0)
            ci0 = len(self.vertices) - 1
            for s in range(sides):
                ns = (s + 1) % sides
                self.add_tri(ci0, ring_indices[0][ns], ring_indices[0][s], material)
            # Cap end
            c1 = rings[-1][0]
            self.vertices.append(c1)
            ci1 = len(self.vertices) - 1
            for s in range(sides):
                ns = (s + 1) % sides
                self.add_tri(ci1, ring_indices[-1][s], ring_indices[-1][ns], material)

    def add_ellipsoid(self, center, rx, ry, rz, yaw=0.0, pitch=0.0, roll=0.0, segs=12, rings=8, material="crimson_scales"):
        cy, sy = math.cos(yaw), math.sin(yaw)
        cp, sp = math.cos(pitch), math.sin(pitch)
        cr, sr = math.cos(roll), math.sin(roll)

        def rot(p):
            # Roll Z, Pitch X, Yaw Y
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

    def add_fin(self, base_pt, tip_pt, depth, width, material):
        """Crisp 3D faceted spine fin / fang wedge."""
        d = v_norm(v_sub(tip_pt, base_pt))
        up = (0.0, 1.0, 0.0) if abs(d[1]) < 0.9 else (0.0, 0.0, 1.0)
        side = v_norm(v_cross(d, up))
        fwd = v_norm(v_cross(side, d))

        p0 = v_add(base_pt, v_scale(side, -width * 0.5))
        p1 = v_add(base_pt, v_scale(side, width * 0.5))
        p2 = v_add(base_pt, v_scale(fwd, depth * 0.5))
        p3 = v_add(base_pt, v_scale(fwd, -depth * 0.5))
        idx = []
        for p in (p0, p1, p2, p3, tip_pt):
            self.vertices.append(p)
            idx.append(len(self.vertices) - 1)
        i0, i1, i2, i3, itip = idx
        self.add_tri(i0, i2, itip, material)
        self.add_tri(i2, i1, itip, material)
        self.add_tri(i1, i3, itip, material)
        self.add_tri(i3, i0, itip, material)
        self.add_quad(i0, i3, i1, i2, material)

    def add_membrane_panel(self, a, b, c, thickness, material):
        """Watertight thin double-sided 3D triangle membrane."""
        n = v_norm(v_cross(v_sub(b, a), v_sub(c, a)))
        off = v_scale(n, thickness * 0.5)
        top = [v_add(p, off) for p in (a, b, c)]
        bot = [v_sub(p, off) for p in (a, b, c)]
        ti = []
        bi = []
        for p in top:
            self.vertices.append(p)
            ti.append(len(self.vertices) - 1)
        for p in bot:
            self.vertices.append(p)
            bi.append(len(self.vertices) - 1)
        self.add_tri(ti[0], ti[1], ti[2], material)
        self.add_tri(bi[0], bi[2], bi[1], material)
        for k in range(3):
            nk = (k + 1) % 3
            self.add_quad(ti[k], bi[k], bi[nk], ti[nk], material)

    def write(self, path: Path):
        mtl = path.with_suffix(".mtl")
        with mtl.open("w", encoding="utf-8") as f:
            f.write("# Crimson Sky Dragon PBR material definitions (GameConfig.Palette aligned)\n")
            for name, (rgb, metallic, roughness, alpha) in self.materials.items():
                f.write(f"newmtl {name}\n")
                f.write(f"Kd {rgb[0]:.5f} {rgb[1]:.5f} {rgb[2]:.5f}\n")
                spec = max(0.06, metallic)
                f.write(f"Ks {spec:.4f} {spec:.4f} {spec:.4f}\n")
                f.write(f"Ns {max(10.0, (1.0 - roughness) * 110.0):.2f}\n")
                f.write(f"d {alpha:.3f}\n")
                if name == "amber_glow":
                    f.write("Ke 0.96000 0.78000 0.35000\n")
                f.write("illum 2\n\n")

        tri_count = 0
        with path.open("w", encoding="utf-8") as f:
            f.write(f"mtllib {mtl.name}\no {self.name}\n")
            for v in self.vertices:
                f.write(f"v {v[0]:.6f} {v[1]:.6f} {v[2]:.6f}\n")
            for uv in self.uvs:
                f.write(f"vt {uv[0]:.5f} {uv[1]:.5f}\n")
            active = None
            for face, mat in self.faces:
                if mat != active:
                    f.write(f"usemtl {mat}\n")
                    active = mat
                f.write("f " + " ".join(f"{idx + 1}/1" for idx in face) + "\n")
                tri_count += len(face) - 2
        print(f"{path.name}: {len(self.vertices)} vertices, {tri_count} triangles, {path.stat().st_size:,} bytes")
        return tri_count


def build_crimson_dragon() -> DragonMesh:
    # Colors aligned with GameConfig.Palette
    mats = {
        "crimson_scales": ((0.698, 0.231, 0.294), 0.22, 0.38, 1.0),   # #B23B4B
        "dark_crimson":   ((0.410, 0.125, 0.175), 0.25, 0.42, 1.0),   # #69202D
        "warm_gold":      ((0.839, 0.659, 0.306), 0.78, 0.24, 1.0),   # #D6A84E
        "amber_glow":     ((0.980, 0.800, 0.380), 0.15, 0.15, 1.0),   # #FACC61
        "wing_membrane":  ((0.890, 0.420, 0.392), 0.10, 0.22, 0.84),  # #E36B64 translucent ruby
        "ivory_horn":     ((0.960, 0.940, 0.880), 0.28, 0.30, 1.0),   # #F5F0E0
    }
    mesh = DragonMesh("Crimson_Sky_Dragon", mats)

    # 1. Sculpted Torso -> S-Curved Neck Spine (facing -Z)
    torso_rings = [
        ((0.0, -0.04, 1.15), (0.0, 0.08, -1.0), 0.42, 0.38, 0.0),
        ((0.0, 0.02, 0.62),  (0.0, 0.06, -1.0), 0.58, 0.52, 0.0),
        ((0.0, 0.08, 0.05),  (0.0, 0.05, -1.0), 0.74, 0.68, 0.0),
        ((0.0, 0.14, -0.55), (0.0, 0.14, -1.0), 0.78, 0.72, 0.0),
        ((0.0, 0.28, -1.02), (0.0, 0.55, -0.85), 0.58, 0.56, 0.0),
        ((0.0, 0.62, -1.32), (0.0, 0.78, -0.62), 0.44, 0.44, 0.0),
        ((0.0, 1.02, -1.52), (0.0, 0.86, -0.50), 0.36, 0.38, 0.0),
        ((0.0, 1.42, -1.66), (0.0, 0.68, -0.72), 0.31, 0.32, 0.0),
        ((0.0, 1.72, -1.84), (0.0, 0.22, -0.97), 0.34, 0.32, 0.0),
    ]
    mesh.add_loft(torso_rings, sides=14, material="crimson_scales")

    # Armored Ventral Belly Scute Plates & Chest Keel
    for i in range(6):
        t = i / 5.0
        z = -0.85 + t * 1.65
        y = -0.44 + t * 0.24
        mesh.add_ellipsoid((0.0, y, z), 0.48 - t * 0.16, 0.18, 0.34, pitch=-0.12, segs=10, rings=6, material="warm_gold")
    mesh.add_ellipsoid((0.0, -0.14, -0.78), 0.50, 0.38, 0.62, pitch=0.28, segs=10, rings=6, material="warm_gold")

    # 2. Noble Sculpted Dragon Skull, Brow Ridges, Snout, Snarling Jaw & Fangs
    hx, hy, hz = 0.0, 1.84, -2.02
    mesh.add_ellipsoid((hx, hy, hz), 0.50, 0.42, 0.62, segs=14, rings=8, material="crimson_scales")
    mesh.add_ellipsoid((hx, hy - 0.06, hz - 0.64), 0.34, 0.26, 0.56, pitch=0.06, segs=12, rings=6, material="crimson_scales")
    mesh.add_ellipsoid((hx, hy - 0.30, hz - 0.54), 0.28, 0.14, 0.52, pitch=0.22, segs=10, rings=6, material="dark_crimson")
    mesh.add_ellipsoid((hx, hy - 0.18, hz - 0.46), 0.20, 0.10, 0.26, segs=8, rings=5, material="amber_glow")

    # Nasal Horn
    mesh.add_fin((0.0, hy + 0.10, hz - 0.96), (0.0, hy + 0.46, hz - 1.24), depth=0.18, width=0.16, material="ivory_horn")

    for sx in (-1.0, 1.0):
        # Armored Cheek & Brow Ridge
        mesh.add_ellipsoid((sx * 0.36, hy + 0.16, hz - 0.22), 0.16, 0.12, 0.36, yaw=-sx * 0.18, pitch=0.12, segs=8, rings=5, material="dark_crimson")
        # Glowing Amber Eye
        mesh.add_ellipsoid((sx * 0.37, hy + 0.04, hz - 0.36), 0.10, 0.09, 0.18, yaw=-sx * 0.2, segs=8, rings=5, material="amber_glow")
        # Upper & Lower Fangs
        mesh.add_fin((sx * 0.17, hy - 0.16, hz - 0.98), (sx * 0.17, hy - 0.34, hz - 1.04), depth=0.08, width=0.07, material="ivory_horn")
        mesh.add_fin((sx * 0.14, hy - 0.26, hz - 0.88), (sx * 0.14, hy - 0.14, hz - 0.92), depth=0.07, width=0.06, material="ivory_horn")
        # Swept 5-Segment Curved Crown Horns
        horn_rings = []
        for k in range(5):
            ht = k / 4.0
            hp = (
                sx * (0.26 + ht * 0.42),
                hy + 0.28 + math.sin(ht * 1.45) * 0.56,
                hz + 0.08 + ht * 0.96,
            )
            tang = (sx * 0.35, 0.45 - ht * 0.25, 0.85)
            rad = 0.13 * (1.0 - ht * 0.76)
            horn_rings.append((hp, tang, rad, rad, 0.0))
        mesh.add_loft(horn_rings, sides=8, material="warm_gold")
        # Cheek Ear Fin
        mesh.add_fin((sx * 0.42, hy - 0.04, hz + 0.12), (sx * 0.72, hy + 0.08, hz + 0.56), depth=0.12, width=0.10, material="warm_gold")

    # 3. Dorsal Spine Crest along Neck & Back
    spine_pts = [
        ((0.0, 1.56, -1.52), (0.0, 1.88, -1.36)),
        ((0.0, 1.18, -1.34), (0.0, 1.48, -1.16)),
        ((0.0, 0.78, -1.12), (0.0, 1.08, -0.92)),
        ((0.0, 0.78, -0.60), (0.0, 1.18, -0.44)),
        ((0.0, 0.74, -0.10), (0.0, 1.12, 0.08)),
        ((0.0, 0.66, 0.42),  (0.0, 0.98, 0.58)),
        ((0.0, 0.52, 0.88),  (0.0, 0.80, 1.04)),
    ]
    for bp, tp in spine_pts:
        mesh.add_fin(bp, tp, depth=0.22, width=0.10, material="warm_gold")

    # 4. Four Muscular Clawed Limbs & Sleek Armored Shoulder Guards
    for sx in (-1.0, 1.0):
        # Sleek Contoured Shoulder Armor + Forelimb
        mesh.add_ellipsoid((sx * 0.54, 0.32, -0.66), 0.24, 0.22, 0.36, yaw=-sx * 0.22, roll=-sx * 0.42, segs=10, rings=6, material="dark_crimson")
        mesh.add_ellipsoid((sx * 0.56, 0.40, -0.66), 0.16, 0.10, 0.32, yaw=-sx * 0.22, roll=-sx * 0.42, segs=8, rings=5, material="warm_gold")
        mesh.add_ellipsoid((sx * 0.58, -0.22, -0.76), 0.18, 0.44, 0.21, pitch=-0.22, roll=-sx * 0.14, segs=8, rings=6, material="crimson_scales")
        for toe in (-0.18, 0.0, 0.18):
            mesh.add_fin((sx * 0.58 + toe * 0.4, -0.60, -0.82), (sx * 0.58 + toe * 0.7, -0.66, -1.12), depth=0.09, width=0.08, material="ivory_horn")

        # Hind Thigh + Shin + Talons
        mesh.add_ellipsoid((sx * 0.56, 0.04, 0.64), 0.27, 0.44, 0.33, pitch=0.36, roll=-sx * 0.16, segs=10, rings=6, material="dark_crimson")
        mesh.add_ellipsoid((sx * 0.56, -0.40, 0.76), 0.17, 0.38, 0.19, pitch=-0.28, segs=8, rings=6, material="crimson_scales")
        for toe in (-0.16, 0.0, 0.16):
            mesh.add_fin((sx * 0.56 + toe * 0.4, -0.72, 0.66), (sx * 0.56 + toe * 0.7, -0.76, 0.36), depth=0.09, width=0.08, material="ivory_horn")

    # 5. Swept Articulated 2-Joint Soaring Bat-Dragon Wings (~7.4 stud wingspan)
    for sx in (-1.0, 1.0):
        sh = (sx * 0.46, 0.58, -0.34)
        elbow = (sx * 1.78, 1.68, -0.46)
        flank = (sx * 0.30, 0.22, 0.96)
        elbow_trail = (sx * 1.46, 0.92, 0.98)

        # Wing Arm Humerus
        mesh.add_loft([
            (sh, v_sub(elbow, sh), 0.15, 0.14, 0.0),
            (elbow, v_sub(elbow, sh), 0.12, 0.11, 0.0),
        ], sides=8, material="dark_crimson")

        # Inner Wing Membrane
        mesh.add_membrane_panel(sh, elbow, elbow_trail, 0.035, "wing_membrane")
        mesh.add_membrane_panel(sh, elbow_trail, flank, 0.035, "wing_membrane")

        # Wrist Knuckle + Wing Thumb Claw
        mesh.add_ellipsoid(elbow, 0.14, 0.13, 0.14, segs=8, rings=5, material="warm_gold")
        mesh.add_fin(elbow, (elbow[0] + sx * 0.12, elbow[1] + 0.34, elbow[2] - 0.38), depth=0.10, width=0.09, material="ivory_horn")

        # Outer Wing Phalanx Spars + Stretched Webbing
        tip1 = (sx * 3.62, 2.48, -0.62)
        tip2 = (sx * 3.30, 1.78, 0.48)
        tip3 = (sx * 2.66, 1.12, 1.18)
        for idx_s, tip in enumerate((tip1, tip2, tip3)):
            mesh.add_loft([
                (elbow, v_sub(tip, elbow), 0.085 - idx_s * 0.014, 0.085 - idx_s * 0.014, 0.0),
                (tip, v_sub(tip, elbow), 0.032, 0.032, 0.0),
            ], sides=6, material="amber_glow" if idx_s == 0 else "dark_crimson")

        mesh.add_membrane_panel(elbow, tip1, tip2, 0.030, "wing_membrane")
        mesh.add_membrane_panel(elbow, tip2, tip3, 0.030, "wing_membrane")
        mesh.add_membrane_panel(elbow, tip3, elbow_trail, 0.030, "wing_membrane")

    # 6. Five-Segment S-Curved Whip Tail + Twin-Barbed Gold Spade Blade
    tail_rings = []
    for k in range(6):
        tt = k / 5.0
        tp = (math.sin(tt * 2.4) * 0.42, 0.04 + tt * 0.36, 1.12 + tt * 2.15)
        tang = (math.cos(tt * 2.4) * 0.35, 0.16, 1.0)
        rad = 0.36 * (1.0 - tt * 0.72)
        tail_rings.append((tp, tang, rad, rad * 0.9, 0.0))
        if k < 5:
            mesh.add_fin((tp[0], tp[1] + rad * 0.7, tp[2]), (tp[0], tp[1] + rad * 0.7 + 0.34 * (1 - tt * 0.5), tp[2] + 0.16), depth=0.14, width=0.07, material="warm_gold")
    mesh.add_loft(tail_rings, sides=10, material="crimson_scales")

    tail_end = tail_rings[-1][0]
    mesh.add_ellipsoid(tail_end, 0.14, 0.12, 0.16, segs=8, rings=5, material="amber_glow")
    mesh.add_membrane_panel(tail_end, (tail_end[0] - 0.32, tail_end[1] + 0.08, tail_end[2] + 0.44), (tail_end[0], tail_end[1], tail_end[2] + 0.68), 0.045, "warm_gold")
    mesh.add_membrane_panel(tail_end, (tail_end[0], tail_end[1], tail_end[2] + 0.68), (tail_end[0] + 0.32, tail_end[1] + 0.08, tail_end[2] + 0.44), 0.045, "warm_gold")

    return mesh


def main():
    mesh = build_crimson_dragon()
    obj_path = ROOT / "Crimson_Sky_Dragon.obj"
    tris = mesh.write(obj_path)
    zip_path = ROOT / "Crimson_Dragon_Studio_Import_Kit.zip"
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for fname in ("Crimson_Sky_Dragon.obj", "Crimson_Sky_Dragon.mtl", "MODEL_SPEC.md"):
            fp = ROOT / fname
            if fp.exists():
                zf.write(fp, arcname=fname)
    print(f"Packaged {zip_path.name} ({zip_path.stat().st_size:,} bytes), total {tris} triangles.")


if __name__ == "__main__":
    main()
