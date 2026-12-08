#!/usr/bin/env python3
"""Inspect & render Pet_phoenix_Studio_Ready.glb into Solar_Phoenix_GLB_Preview.png."""
from __future__ import annotations

import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DRAGON_DIR = ROOT.parent / "dragon"
sys.path.insert(0, str(DRAGON_DIR))

import inspect_and_render_glb as glb_ren

SRC = ROOT / "Pet_phoenix_Studio_Ready.glb"
OUT = ROOT / "Solar_Phoenix_GLB_Preview.png"


def main():
    gltf, bin_data, _ = glb_ren.parse_glb(SRC)
    nodes = gltf.get("nodes", [])
    meshes = gltf.get("meshes", [])
    materials = gltf.get("materials", [])
    scene_nodes = gltf["scenes"][gltf.get("scene", 0)].get("nodes", [])

    all_verts = []
    all_tris = []
    node_stats = []
    nan_count = 0

    def walk(nidx, parent_m):
        nonlocal nan_count
        node = nodes[nidx]
        m = glb_ren.mat4_mul(parent_m, glb_ren.trs_to_mat4(node))
        if "mesh" in node:
            mesh = meshes[node["mesh"]]
            nv = 0
            nt = 0
            zs = []
            for prim in mesh.get("primitives", []):
                pos = glb_ren.read_accessor(gltf, bin_data, prim["attributes"]["POSITION"])
                base_v = len(all_verts)
                for p in pos:
                    if any(math.isnan(c) or math.isinf(c) for c in p):
                        nan_count += 1
                    wp = glb_ren.mat4_transform_pt(m, p)
                    all_verts.append(wp)
                    zs.append(wp[2])
                nv += len(pos)
                indices = glb_ren.read_accessor(gltf, bin_data, prim["indices"]) if "indices" in prim else list(range(len(pos)))

                mat_idx = prim.get("material", None)
                col = (0.9, 0.35, 0.1)
                alpha = 1.0
                emit = 0.0
                if mat_idx is not None and mat_idx < len(materials):
                    mat = materials[mat_idx]
                    pbr = mat.get("pbrMetallicRoughness", {})
                    bc = pbr.get("baseColorFactor", [0.8, 0.8, 0.8, 1.0])
                    col = tuple(min(1.0, max(0.0, c ** (1.0 / 2.2))) for c in bc[:3])
                    alpha = bc[3] if len(bc) > 3 else 1.0
                    ef = mat.get("emissiveFactor", [0.0, 0.0, 0.0])
                    if sum(ef) > 0.01:
                        emit = 1.0
                        col = tuple(min(1.0, max(col[k], ef[k] ** (1.0 / 2.2))) for k in range(3))

                for i in range(0, len(indices) - 2, 3):
                    all_tris.append((base_v + indices[i], base_v + indices[i + 1], base_v + indices[i + 2], col, alpha, emit))
                    nt += 1
            node_stats.append((node.get("name", f"node_{nidx}"), nv, nt, min(zs) if zs else 0.0, max(zs) if zs else 0.0))
        for ch in node.get("children", []):
            walk(ch, m)

    for r in scene_nodes:
        walk(r, glb_ren.mat4_identity())

    xs = [v[0] for v in all_verts]
    ys = [v[1] for v in all_verts]
    zs = [v[2] for v in all_verts]
    bbox = ((min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs)))
    print(f"Verts: {len(all_verts):,} | Tris: {len(all_tris):,} | NaN/Inf: {nan_count}")
    print(f"BBox X={bbox[0][0]:.2f}..{bbox[0][1]:.2f} ({bbox[0][1]-bbox[0][0]:.2f}) Y={bbox[1][0]:.2f}..{bbox[1][1]:.2f} ({bbox[1][1]-bbox[1][0]:.2f}) Z={bbox[2][0]:.2f}..{bbox[2][1]:.2f} ({bbox[2][1]-bbox[2][0]:.2f})")
    for n, nv, nt, zmin, zmax in node_stats:
        print(f"  - {n:20s}: {nv:5d}v {nt:5d}t Z=[{zmin:5.2f},{zmax:5.2f}]")

    W, H = 1280, 640
    half = W // 2
    buf = bytearray(W * H * 3)
    for y in range(H):
        t = y / (H - 1)
        r = int(20 * (1 - t) + 52 * t)
        g = int(28 * (1 - t) + 74 * t)
        b = int(42 * (1 - t) + 104 * t)
        row_off = y * W * 3
        for x in range(W):
            i = row_off + x * 3
            if abs(x - half) < 2:
                buf[i], buf[i + 1], buf[i + 2] = 110, 128, 148
            else:
                buf[i], buf[i + 1], buf[i + 2] = r, g, b

    cx = (bbox[0][0] + bbox[0][1]) * 0.5
    cy = (bbox[1][0] + bbox[1][1]) * 0.5
    cz = (bbox[2][0] + bbox[2][1]) * 0.5
    target = (cx, cy, cz)

    # Head faces -Z: 3/4 Front-Hero from (-X, +Y, -Z)
    glb_ren.render_panel(
        buf, W, H, 0, half, all_verts, all_tris,
        cam=(cx - 6.8, cy + 3.1, cz - 7.4),
        target=target,
        light=glb_ren.norm((-0.45, 0.80, -0.55)),
        rim=glb_ren.norm((0.6, 0.35, 0.7)),
    )
    # Right panel: Side profile looking from +X toward head(-Z)/tail(+Z)
    glb_ren.render_panel(
        buf, W, H, half, half, all_verts, all_tris,
        cam=(cx + 10.5, cy + 0.9, cz),
        target=target,
        light=glb_ren.norm((0.55, 0.78, -0.35)),
        rim=glb_ren.norm((-0.6, 0.35, 0.6)),
    )

    glb_ren.save_png(OUT, buf, W, H)
    print(f"Saved {OUT.name} ({OUT.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
