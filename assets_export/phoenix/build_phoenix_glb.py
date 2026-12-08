#!/usr/bin/env python3
"""Build Pet_phoenix_Studio_Ready.glb (Solar Phoenix) — sculpted multi-node PBR glTF 2.0 binary GLB facing -Z."""
from __future__ import annotations

import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parent
OUT_GLB = ROOT / "Pet_phoenix_Studio_Ready.glb"


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_mul(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_norm(a):
    m = math.sqrt(v_dot(a, a)) or 1.0
    return (a[0] / m, a[1] / m, a[2] / m)


class PartBuilder:
    def __init__(self, name: str):
        self.name = name
        self.prims: dict[str, tuple[list[tuple[float, float, float]], list[int]]] = {}

    def _bucket(self, mat: str):
        if mat not in self.prims:
            self.prims[mat] = ([], [])
        return self.prims[mat]

    def add_tri(self, mat: str, a, b, c):
        pos, idx = self._bucket(mat)
        base = len(pos)
        pos.extend([a, b, c])
        idx.extend([base, base + 1, base + 2])

    def add_quad(self, mat: str, a, b, c, d):
        self.add_tri(mat, a, b, c)
        self.add_tri(mat, a, c, d)

    def add_loft(self, mat: str, rings: list[list[tuple[float, float, float]]], cap_start=True, cap_end=True):
        pos, idx = self._bucket(mat)
        n_ring = len(rings[0])
        base_rings = []
        for ring in rings:
            rbase = len(pos)
            pos.extend(ring)
            base_rings.append(rbase)

        for r in range(len(rings) - 1):
            a0 = base_rings[r]
            b0 = base_rings[r + 1]
            for i in range(n_ring):
                j = (i + 1) % n_ring
                idx.extend([a0 + i, b0 + i, b0 + j])
                idx.extend([a0 + i, b0 + j, a0 + j])

        if cap_start and n_ring >= 3:
            c_pt = tuple(sum(p[k] for p in rings[0]) / n_ring for k in range(3))
            c_idx = len(pos)
            pos.append(c_pt)
            a0 = base_rings[0]
            for i in range(n_ring):
                j = (i + 1) % n_ring
                idx.extend([c_idx, a0 + j, a0 + i])

        if cap_end and n_ring >= 3:
            c_pt = tuple(sum(p[k] for p in rings[-1]) / n_ring for k in range(3))
            c_idx = len(pos)
            pos.append(c_pt)
            b0 = base_rings[-1]
            for i in range(n_ring):
                j = (i + 1) % n_ring
                idx.extend([c_idx, b0 + i, b0 + j])

    def add_tube_curve(self, mat: str, spine: list[tuple[tuple[float, float, float], float, float]], sides=12, cap_start=True, cap_end=True):
        rings = []
        n = len(spine)
        prev_up = (0.0, 1.0, 0.0)
        for i, (pt, rx, ry) in enumerate(spine):
            if i == 0:
                tangent = v_norm(v_sub(spine[1][0], pt))
            elif i == n - 1:
                tangent = v_norm(v_sub(pt, spine[i - 1][0]))
            else:
                tangent = v_norm(v_sub(spine[i + 1][0], spine[i - 1][0]))

            ref = prev_up
            if abs(v_dot(tangent, ref)) > 0.94:
                ref = (1.0, 0.0, 0.0)
            right = v_norm(v_cross(tangent, ref))
            up = v_norm(v_cross(right, tangent))
            prev_up = up

            ring = []
            for s in range(sides):
                ang = (2.0 * math.pi * s) / sides
                ca, sa = math.cos(ang) * rx, math.sin(ang) * ry
                p = v_add(pt, v_add(v_mul(right, ca), v_mul(up, sa)))
                ring.append(p)
            rings.append(ring)
        self.add_loft(mat, rings, cap_start=cap_start, cap_end=cap_end)

    def add_uv_sphere(self, mat: str, center, rx, ry, rz, segs=12, rings_cnt=8):
        pos, idx = self._bucket(mat)
        grid = []
        for j in range(rings_cnt + 1):
            phi = math.pi * j / rings_cnt
            y = math.cos(phi) * ry
            r = math.sin(phi)
            row = []
            for i in range(segs):
                theta = 2.0 * math.pi * i / segs
                x = r * math.cos(theta) * rx
                z = r * math.sin(theta) * rz
                row.append(len(pos))
                pos.append((center[0] + x, center[1] + y, center[2] + z))
            grid.append(row)

        for j in range(rings_cnt):
            for i in range(segs):
                ni = (i + 1) % segs
                p00, p01 = grid[j][i], grid[j][ni]
                p10, p11 = grid[j + 1][i], grid[j + 1][ni]
                if j > 0:
                    idx.extend([p00, p10, p11])
                if j < rings_cnt - 1:
                    idx.extend([p00, p11, p01])

    def add_curved_plume_ribbon(
        self,
        mat: str,
        spine_pts: list[tuple[float, float, float]],
        widths: list[float],
        thicknesses: list[float],
        bank_roll=0.0,
    ):
        """Sculpt a solid 4-sided diamond-section feather/plume along a smooth 3D curve."""
        rings = []
        n = len(spine_pts)
        prev_up = (0.0, 1.0, 0.0)
        for i, pt in enumerate(spine_pts):
            if i == 0:
                tangent = v_norm(v_sub(spine_pts[1], pt))
            elif i == n - 1:
                tangent = v_norm(v_sub(pt, spine_pts[i - 1]))
            else:
                tangent = v_norm(v_sub(spine_pts[i + 1], spine_pts[i - 1]))

            ref = prev_up
            if abs(v_dot(tangent, ref)) > 0.94:
                ref = (1.0, 0.0, 0.0)
            right = v_norm(v_cross(tangent, ref))
            up = v_norm(v_cross(right, tangent))
            prev_up = up

            if abs(bank_roll) > 1e-4:
                cr, sr = math.cos(bank_roll), math.sin(bank_roll)
                r2 = v_add(v_mul(right, cr), v_mul(up, sr))
                u2 = v_add(v_mul(right, -sr), v_mul(up, cr))
                right, up = r2, u2

            w = widths[i]
            th = thicknesses[i]
            # 4-point diamond airfoil cross-section
            rings.append([
                v_add(pt, v_mul(right, -w)),
                v_add(pt, v_mul(up, th)),
                v_add(pt, v_mul(right, w)),
                v_add(pt, v_mul(up, -th)),
            ])
        self.add_loft(mat, rings, cap_start=True, cap_end=True)

    def add_wing_membrane_sheet(self, mat: str, lead_pts: list[tuple[float, float, float]], trail_pts: list[tuple[float, float, float]], thickness=0.032):
        """Create a closed double-sided solid wing web between leading edge and trailing scallop."""
        pos, idx = self._bucket(mat)
        n = len(lead_pts)
        top_lead, top_trail, bot_lead, bot_trail = [], [], [], []
        for i in range(n):
            lp, tp = lead_pts[i], trail_pts[i]
            up = (0.0, 1.0, 0.0)
            half = v_mul(up, thickness * 0.5)
            top_lead.append(len(pos)); pos.append(v_add(lp, half))
            top_trail.append(len(pos)); pos.append(v_add(tp, half))
            bot_lead.append(len(pos)); pos.append(v_sub(lp, half))
            bot_trail.append(len(pos)); pos.append(v_sub(tp, half))

        for i in range(n - 1):
            # Top & bottom faces
            idx.extend([top_lead[i], top_lead[i + 1], top_trail[i + 1]])
            idx.extend([top_lead[i], top_trail[i + 1], top_trail[i]])
            idx.extend([bot_lead[i], bot_trail[i + 1], bot_lead[i + 1]])
            idx.extend([bot_lead[i], bot_trail[i], bot_trail[i + 1]])
            # Trailing edge rim
            idx.extend([top_trail[i], top_trail[i + 1], bot_trail[i + 1]])
            idx.extend([top_trail[i], bot_trail[i + 1], bot_trail[i]])


def build_phoenix() -> list[PartBuilder]:
    parts: list[PartBuilder] = []

    # 1. Torso (rich sculpted chest + proud golden breast armor plates)
    torso = PartBuilder("Torso")
    torso.add_tube_curve(
        "Plumage_Ember",
        [
            ((0.0, 1.38, -0.78), 0.28, 0.28),
            ((0.0, 1.24, -0.44), 0.43, 0.45),
            ((0.0, 1.15, -0.02), 0.44, 0.43),
            ((0.0, 1.08, 0.40), 0.34, 0.33),
            ((0.0, 1.04, 0.78), 0.22, 0.21),
            ((0.0, 1.02, 1.04), 0.13, 0.12),
        ],
        sides=14,
    )
    # Proud golden breast keel & layered breastplates
    torso.add_tube_curve(
        "Plumage_Gold",
        [
            ((0.0, 1.24, -0.82), 0.20, 0.16),
            ((0.0, 1.02, -0.52), 0.33, 0.22),
            ((0.0, 0.88, -0.14), 0.31, 0.20),
            ((0.0, 0.90, 0.26), 0.20, 0.14),
            ((0.0, 0.95, 0.56), 0.10, 0.08),
        ],
        sides=10,
    )
    # Dorsal back gold spine scales
    for k in range(5):
        z_s = -0.35 + k * 0.26
        y_s = 1.54 - k * 0.06
        torso.add_curved_plume_ribbon(
            "Feather_Sunburst",
            [(0.0, y_s - 0.03, z_s - 0.08), (0.0, y_s + 0.05, z_s), (0.0, y_s + 0.02, z_s + 0.16)],
            widths=[0.08, 0.06, 0.015],
            thicknesses=[0.04, 0.035, 0.01],
        )
    parts.append(torso)

    # 2. Neck (smooth S-curve + proud golden throat ruff)
    neck = PartBuilder("Neck")
    neck.add_tube_curve(
        "Plumage_Ember",
        [
            ((0.0, 1.32, -0.72), 0.25, 0.25),
            ((0.0, 1.58, -0.96), 0.20, 0.21),
            ((0.0, 1.88, -1.10), 0.165, 0.175),
            ((0.0, 2.15, -1.16), 0.155, 0.16),
            ((0.0, 2.33, -1.24), 0.16, 0.155),
        ],
        sides=12,
    )
    neck.add_tube_curve(
        "Plumage_Gold",
        [
            ((0.0, 1.30, -0.84), 0.17, 0.11),
            ((0.0, 1.58, -1.04), 0.13, 0.09),
            ((0.0, 1.90, -1.17), 0.10, 0.075),
            ((0.0, 2.18, -1.22), 0.08, 0.06),
        ],
        sides=8,
    )
    for side_s in (-1, 1):
        neck.add_curved_plume_ribbon(
            "Plumage_Gold",
            [(side_s * 0.14, 1.50, -0.86), (side_s * 0.26, 1.40, -0.66), (side_s * 0.34, 1.28, -0.42)],
            widths=[0.09, 0.10, 0.02],
            thicknesses=[0.045, 0.04, 0.015],
            bank_roll=side_s * 0.35,
        )
    parts.append(neck)

    # 3. Head
    head = PartBuilder("Head")
    head.add_tube_curve(
        "Plumage_Ember",
        [
            ((0.0, 2.34, -1.15), 0.18, 0.17),
            ((0.0, 2.39, -1.32), 0.20, 0.19),
            ((0.0, 2.36, -1.48), 0.16, 0.15),
            ((0.0, 2.30, -1.61), 0.10, 0.095),
        ],
        sides=12,
    )
    for side_s in (-1, 1):
        head.add_curved_plume_ribbon(
            "Plumage_Gold",
            [(side_s * 0.12, 2.44, -1.46), (side_s * 0.19, 2.48, -1.26), (side_s * 0.25, 2.50, -1.00)],
            widths=[0.055, 0.065, 0.018],
            thicknesses=[0.032, 0.028, 0.01],
            bank_roll=side_s * 0.25,
        )
    parts.append(head)

    # 4. Beak (curved eagle/phoenix beak)
    beak = PartBuilder("Beak")
    beak.add_tube_curve(
        "Beak_ObsidianGold",
        [
            ((0.0, 2.31, -1.56), 0.10, 0.09),
            ((0.0, 2.29, -1.72), 0.072, 0.070),
            ((0.0, 2.23, -1.87), 0.044, 0.048),
            ((0.0, 2.13, -1.94), 0.014, 0.018),
        ],
        sides=8,
    )
    beak.add_tube_curve(
        "Beak_ObsidianGold",
        [
            ((0.0, 2.21, -1.55), 0.072, 0.045),
            ((0.0, 2.17, -1.70), 0.046, 0.034),
            ((0.0, 2.14, -1.81), 0.020, 0.018),
        ],
        sides=8,
    )
    parts.append(beak)

    # 5. CrestPlumes (solid thick solar crown flames curving backward)
    crest = PartBuilder("CrestPlumes")
    crest_curves = [
        ("Flame_Crest_Glow", [(0.0, 2.48, -1.36), (0.0, 2.74, -1.12), (0.0, 2.92, -0.78), (0.0, 2.94, -0.36)], 0.09, 0.042),
        ("Plumage_Gold", [(-0.08, 2.46, -1.32), (-0.19, 2.66, -1.08), (-0.30, 2.78, -0.78), (-0.38, 2.76, -0.44)], 0.075, 0.036),
        ("Plumage_Gold", [(0.08, 2.46, -1.32), (0.19, 2.66, -1.08), (0.30, 2.78, -0.78), (0.38, 2.76, -0.44)], 0.075, 0.036),
        ("Flame_Crest_Glow", [(-0.14, 2.38, -1.26), (-0.26, 2.46, -1.02), (-0.38, 2.48, -0.74), (-0.44, 2.44, -0.48)], 0.06, 0.030),
        ("Flame_Crest_Glow", [(0.14, 2.38, -1.26), (0.26, 2.46, -1.02), (0.38, 2.48, -0.74), (0.44, 2.44, -0.48)], 0.06, 0.030),
    ]
    for mat, pts, w0, th0 in crest_curves:
        crest.add_curved_plume_ribbon(
            mat,
            pts,
            widths=[w0 * 0.7, w0, w0 * 0.8, 0.015],
            thicknesses=[th0, th0, th0 * 0.7, 0.012],
        )
    parts.append(crest)

    # 6. Eyes
    eyes = PartBuilder("Eyes")
    for side_s in (-1, 1):
        eyes.add_uv_sphere("Flame_Crest_Glow", (side_s * 0.145, 2.38, -1.44), 0.052, 0.048, 0.052, segs=10, rings_cnt=6)
    parts.append(eyes)

    # 7. WingBones + Shoulder Coverts (swept aerodynamic arch)
    wing_bones = PartBuilder("WingBones")
    for side_s in (-1, 1):
        wing_bones.add_tube_curve(
            "Plumage_Gold",
            [
                ((side_s * 0.34, 1.38, -0.34), 0.13, 0.12),
                ((side_s * 0.92, 1.78, -0.48), 0.10, 0.09),
                ((side_s * 1.66, 2.16, -0.50), 0.08, 0.075),
                ((side_s * 2.45, 2.26, -0.20), 0.055, 0.05),
                ((side_s * 3.02, 2.14, 0.12), 0.022, 0.022),
            ],
            sides=10,
        )
        # Sculpted shoulder armor mantle over the wing root
        wing_bones.add_curved_plume_ribbon(
            "Plumage_Gold",
            [(side_s * 0.30, 1.48, -0.42), (side_s * 0.72, 1.74, -0.40), (side_s * 1.24, 1.98, -0.32)],
            widths=[0.18, 0.16, 0.08],
            thicknesses=[0.07, 0.06, 0.03],
            bank_roll=side_s * 0.35,
        )
    parts.append(wing_bones)

    # 8. WingFeathersPrimary (solid thick overlapping flight feathers + inner coverts)
    wing_prim = PartBuilder("WingFeathersPrimary")
    for side_s in (-1, 1):
        # 8 primary feathers fanning from mid-wing to wingtip
        for i in range(8):
            t = i / 7.0
            rx = side_s * (1.12 + t * 1.82)
            ry = 1.86 + math.sin(t * math.pi * 0.85) * 0.42
            rz = -0.46 + t * 0.54
            span_len = 1.05 + t * 0.62
            p0 = (rx, ry, rz)
            p1 = (rx + side_s * (0.22 + t * 0.28), ry - 0.04, rz + span_len * 0.36)
            p2 = (rx + side_s * (0.42 + t * 0.56), ry - 0.16 - t * 0.08, rz + span_len * 0.74)
            p3 = (rx + side_s * (0.56 + t * 0.78), ry - 0.30 - t * 0.12, rz + span_len)
            mat = "Feather_Sunburst" if i % 2 == 1 else "Plumage_Ember"
            wing_prim.add_curved_plume_ribbon(
                mat,
                [p0, p1, p2, p3],
                widths=[0.11, 0.15, 0.13, 0.025],
                thicknesses=[0.048, 0.045, 0.036, 0.015],
                bank_roll=side_s * (0.32 - t * 0.18),
            )

        # 6 inner secondary feathers hugging the shoulder-to-elbow curve
        for i in range(6):
            t = i / 5.0
            rx = side_s * (0.40 + t * 0.74)
            ry = 1.42 + t * 0.46
            rz = -0.34 - t * 0.10
            p0 = (rx, ry, rz)
            p1 = (rx + side_s * 0.08, ry - 0.06, rz + 0.40)
            p2 = (rx + side_s * 0.16, ry - 0.18, rz + 0.82)
            p3 = (rx + side_s * 0.22, ry - 0.28, rz + 1.15)
            wing_prim.add_curved_plume_ribbon(
                "Plumage_Ember",
                [p0, p1, p2, p3],
                widths=[0.12, 0.15, 0.12, 0.025],
                thicknesses=[0.050, 0.045, 0.035, 0.015],
                bank_roll=side_s * 0.38,
            )
    parts.append(wing_prim)

    # 9. WingFeathersFlame (translucent continuous scalloped flame membrane + fiery lower trail feathers)
    wing_flame = PartBuilder("WingFeathersFlame")
    for side_s in (-1, 1):
        lead = [
            (side_s * 0.36, 1.38, -0.30),
            (side_s * 0.92, 1.76, -0.44),
            (side_s * 1.66, 2.12, -0.44),
            (side_s * 2.45, 2.22, -0.16),
            (side_s * 3.00, 2.12, 0.14),
        ]
        trail = [
            (side_s * 0.48, 1.10, 0.95),
            (side_s * 1.12, 1.38, 1.12),
            (side_s * 1.98, 1.66, 1.24),
            (side_s * 2.86, 1.78, 1.44),
            (side_s * 3.68, 1.74, 1.56),
        ]
        wing_flame.add_wing_membrane_sheet("Wing_Ember_Translucent", lead, trail, thickness=0.038)
        for i in range(5):
            t = i / 4.0
            rx = side_s * (0.65 + t * 2.10)
            ry = 1.55 + t * 0.50
            rz = 0.20 + t * 0.25
            wing_flame.add_curved_plume_ribbon(
                "Wing_Ember_Translucent",
                [
                    (rx, ry, rz),
                    (rx + side_s * 0.22, ry - 0.10, rz + 0.52),
                    (rx + side_s * 0.45, ry - 0.24, rz + 1.15 + t * 0.35),
                ],
                widths=[0.11, 0.12, 0.02],
                thicknesses=[0.032, 0.028, 0.012],
                bank_roll=side_s * 0.25,
            )
    parts.append(wing_flame)

    # 10. TailPlumes (5 gracefully S-curved phoenix ribbon plumes + sculpted solar diamond tips)
    tail = PartBuilder("TailPlumes")
    tail_defs = [
        (0.0, 0.0, 2.72, 0.15, 0.36, "Flame_Crest_Glow"),
        (-0.22, -0.44, 2.42, 0.13, 0.26, "Plumage_Gold"),
        (0.22, 0.44, 2.42, 0.13, 0.26, "Plumage_Gold"),
        (-0.38, -0.82, 2.08, 0.12, 0.16, "Plumage_Ember"),
        (0.38, 0.82, 2.08, 0.12, 0.16, "Plumage_Ember"),
    ]
    for dx0, dx1, z_end, w, y_lift, mat in tail_defs:
        p0 = (dx0 * 0.35, 1.00, 0.92)
        p1 = (dx1 * 0.35, 0.84, 1.38)
        p2 = (dx1 * 0.72, 0.92 + y_lift * 0.55, 1.38 + (z_end - 1.38) * 0.55)
        p3 = (dx1, 1.12 + y_lift, z_end)
        tail.add_curved_plume_ribbon(
            mat,
            [p0, p1, p2, p3],
            widths=[w * 0.65, w, w * 0.9, 0.03],
            thicknesses=[0.045, 0.042, 0.035, 0.018],
        )
        # Sculpted glowing solar diamond tip
        tip_pts = [
            v_add(p3, (0.0, -0.03, -0.10)),
            v_add(p3, (dx1 * 0.04, 0.03, 0.08)),
            v_add(p3, (dx1 * 0.09, 0.11, 0.32)),
        ]
        tail.add_curved_plume_ribbon(
            "Flame_Crest_Glow",
            tip_pts,
            widths=[0.04, w * 1.35, 0.015],
            thicknesses=[0.025, 0.055, 0.015],
        )
    parts.append(tail)

    # 11. Talons (feathered thighs + sturdy raptor legs & 3 front claws + rear spur at Y = 0.000)
    talons = PartBuilder("Talons")
    for side_s in (-1, 1):
        talons.add_tube_curve(
            "Plumage_Ember",
            [
                ((side_s * 0.25, 0.96, 0.10), 0.17, 0.18),
                ((side_s * 0.25, 0.60, 0.16), 0.11, 0.115),
                ((side_s * 0.23, 0.36, 0.08), 0.065, 0.068),
            ],
            sides=10,
        )
        talons.add_tube_curve(
            "Beak_ObsidianGold",
            [
                ((side_s * 0.23, 0.38, 0.08), 0.055, 0.058),
                ((side_s * 0.23, 0.08, 0.02), 0.048, 0.050),
            ],
            sides=8,
        )
        for toe_ang in (-0.38, 0.0, 0.38):
            tx = side_s * 0.23 + math.sin(toe_ang) * 0.24
            tz = 0.02 - math.cos(toe_ang) * 0.28
            talons.add_tube_curve(
                "Beak_ObsidianGold",
                [
                    ((side_s * 0.23, 0.065, 0.02), 0.036, 0.034),
                    ((tx * 0.85 + side_s * 0.03, 0.048, tz * 0.72), 0.028, 0.026),
                    ((tx, 0.014, tz), 0.010, 0.014),
                ],
                sides=6,
            )
        talons.add_tube_curve(
            "Beak_ObsidianGold",
            [
                ((side_s * 0.23, 0.065, 0.02), 0.032, 0.030),
                ((side_s * 0.23, 0.022, 0.22), 0.012, 0.014),
            ],
            sides=6,
        )
    parts.append(talons)

    return parts


def compute_smooth_normals(positions: list[tuple[float, float, float]], indices: list[int]):
    normals = [[0.0, 0.0, 0.0] for _ in positions]
    for i in range(0, len(indices) - 2, 3):
        ia, ib, ic = indices[i], indices[i + 1], indices[i + 2]
        pa, pb, pc = positions[ia], positions[ib], positions[ic]
        fn = v_cross(v_sub(pb, pa), v_sub(pc, pa))
        for k in (ia, ib, ic):
            normals[k][0] += fn[0]
            normals[k][1] += fn[1]
            normals[k][2] += fn[2]
    return [v_norm((n[0], n[1], n[2])) for n in normals]


def export_glb(parts: list[PartBuilder], out_path: Path):
    materials = [
        {
            "name": "Plumage_Ember",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.88, 0.20, 0.04, 1.0],
                "metallicFactor": 0.05,
                "roughnessFactor": 0.44,
            },
        },
        {
            "name": "Plumage_Gold",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.95, 0.66, 0.12, 1.0],
                "metallicFactor": 0.55,
                "roughnessFactor": 0.28,
            },
        },
        {
            "name": "Flame_Crest_Glow",
            "pbrMetallicRoughness": {
                "baseColorFactor": [1.0, 0.85, 0.24, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.22,
            },
            "emissiveFactor": [1.0, 0.62, 0.12],
            "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 2.4}},
        },
        {
            "name": "Feather_Sunburst",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.96, 0.44, 0.06, 1.0],
                "metallicFactor": 0.15,
                "roughnessFactor": 0.36,
            },
        },
        {
            "name": "Wing_Ember_Translucent",
            "alphaMode": "BLEND",
            "doubleSided": True,
            "pbrMetallicRoughness": {
                "baseColorFactor": [1.0, 0.50, 0.10, 0.80],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.34,
            },
            "emissiveFactor": [0.75, 0.28, 0.04],
        },
        {
            "name": "Beak_ObsidianGold",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.20, 0.13, 0.09, 1.0],
                "metallicFactor": 0.45,
                "roughnessFactor": 0.32,
            },
        },
    ]
    mat_index = {m["name"]: idx for idx, m in enumerate(materials)}

    bin_buf = bytearray()
    buffer_views = []
    accessors = []
    meshes = []
    nodes = []

    def append_bytes(data: bytes, target: int) -> int:
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        offset = len(bin_buf)
        bin_buf.extend(data)
        bv_idx = len(buffer_views)
        buffer_views.append(
            {
                "buffer": 0,
                "byteOffset": offset,
                "byteLength": len(data),
                "target": target,
            }
        )
        return bv_idx

    total_verts = 0
    total_tris = 0

    for part in parts:
        primitives = []
        for mat_name, (positions, indices) in part.prims.items():
            normals = compute_smooth_normals(positions, indices)
            pos_bytes = bytearray()
            nrm_bytes = bytearray()
            for p in positions:
                pos_bytes.extend(struct.pack("<3f", *p))
            for n in normals:
                nrm_bytes.extend(struct.pack("<3f", *n))

            use_u32 = len(positions) > 65535
            idx_bytes = bytearray()
            fmt = "<I" if use_u32 else "<H"
            for ix in indices:
                idx_bytes.extend(struct.pack(fmt, ix))

            bv_pos = append_bytes(bytes(pos_bytes), 34962)
            bv_nrm = append_bytes(bytes(nrm_bytes), 34962)
            bv_idx = append_bytes(bytes(idx_bytes), 34963)

            xs = [p[0] for p in positions]
            ys = [p[1] for p in positions]
            zs = [p[2] for p in positions]

            acc_pos = len(accessors)
            accessors.append(
                {
                    "bufferView": bv_pos,
                    "componentType": 5126,
                    "count": len(positions),
                    "type": "VEC3",
                    "min": [min(xs), min(ys), min(zs)],
                    "max": [max(xs), max(ys), max(zs)],
                }
            )
            acc_nrm = len(accessors)
            accessors.append(
                {
                    "bufferView": bv_nrm,
                    "componentType": 5126,
                    "count": len(normals),
                    "type": "VEC3",
                }
            )
            acc_idx = len(accessors)
            accessors.append(
                {
                    "bufferView": bv_idx,
                    "componentType": 5125 if use_u32 else 5123,
                    "count": len(indices),
                    "type": "SCALAR",
                }
            )

            primitives.append(
                {
                    "attributes": {"POSITION": acc_pos, "NORMAL": acc_nrm},
                    "indices": acc_idx,
                    "material": mat_index[mat_name],
                }
            )
            total_verts += len(positions)
            total_tris += len(indices) // 3

        mesh_idx = len(meshes)
        meshes.append({"name": part.name, "primitives": primitives})
        nodes.append({"name": part.name, "mesh": mesh_idx})

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "SkyGreenhouse SculptGLB v1.1"},
        "extensionsUsed": ["KHR_materials_emissive_strength"],
        "scene": 0,
        "scenes": [{"name": "Pet_phoenix", "nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": materials,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(bin_buf)}],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    out = bytearray()
    out += struct.pack("<4sII", b"glTF", 2, total_len)
    out += struct.pack("<I4s", len(json_bytes), b"JSON")
    out += json_bytes
    out += struct.pack("<I4s", len(bin_buf), b"BIN\x00")
    out += bin_buf
    out_path.write_bytes(bytes(out))
    print(f"Built {out_path.name}: {total_verts:,} verts, {total_tris:,} tris, {len(nodes)} nodes, {out_path.stat().st_size:,} bytes")


if __name__ == "__main__":
    export_glb(build_phoenix(), OUT_GLB)
