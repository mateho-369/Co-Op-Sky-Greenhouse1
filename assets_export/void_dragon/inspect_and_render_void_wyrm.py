#!/usr/bin/env python3
"""Inspect public/assets/aistudio/void_dragon.glb, check Roblox orientation/scale, and render multi-view PNG."""
from __future__ import annotations

import json
import math
import shutil
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parent.parent
sys.path.insert(0, str(ROOT.parent / "dragon"))

import inspect_and_render_glb as glb_ren

SRC_GLB = REPO / "public" / "assets" / "aistudio" / "void_dragon.glb"
RAW_COPY = ROOT / "Aether_Void_Wyrm_Raw.glb"
STUDIO_GLB = ROOT / "Pet_void_dragon_Studio_Ready.glb"
OUT_PNG = ROOT / "Void_Wyrm_GLB_Preview.png"


def extract_colors_and_geo(gltf, bin_data):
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
            nv, nt = 0, 0
            xs, ys, zs = [], [], []
            for prim in mesh.get("primitives", []):
                pos = glb_ren.read_accessor(gltf, bin_data, prim["attributes"]["POSITION"])
                base_v = len(all_verts)
                for p in pos:
                    if any(math.isnan(c) or math.isinf(c) for c in p):
                        nan_count += 1
                    wp = glb_ren.mat4_transform_pt(m, p)
                    all_verts.append(wp)
                    xs.append(wp[0]); ys.append(wp[1]); zs.append(wp[2])
                nv += len(pos)
                indices = glb_ren.read_accessor(gltf, bin_data, prim["indices"]) if "indices" in prim else list(range(len(pos)))

                mat_idx = prim.get("material", None)
                col = (0.16, 0.12, 0.32)
                alpha = 1.0
                emit = 0.0
                if mat_idx is not None and mat_idx < len(materials):
                    mat = materials[mat_idx]
                    mname = mat.get("name", "")
                    pbr = mat.get("pbrMetallicRoughness", {})
                    bc = pbr.get("baseColorFactor", None)
                    ef = mat.get("emissiveFactor", [0.0, 0.0, 0.0])
                    if "Obsidian" in mname:
                        col = (0.19, 0.14, 0.37)
                    elif "Membrane" in mname:
                        col = (0.56, 0.29, 0.97)
                        alpha = bc[3] if bc and len(bc) > 3 else 0.66
                        emit = 0.4
                    elif bc is not None:
                        col = tuple(min(1.0, max(0.0, c ** (1.0 / 2.2))) for c in bc[:3])
                        alpha = bc[3] if len(bc) > 3 else 1.0
                    if sum(ef) > 0.2:
                        emit = 1.0
                        col = tuple(min(1.0, max(col[k], ef[k] ** (1.0 / 2.2))) for k in range(3))

                for i in range(0, len(indices) - 2, 3):
                    all_tris.append((base_v + indices[i], base_v + indices[i + 1], base_v + indices[i + 2], col, alpha, emit))
                    nt += 1

            node_stats.append((node.get("name", f"node_{nidx}"), nv, nt, (min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs))))
        for ch in node.get("children", []):
            walk(ch, m)

    for r in scene_nodes:
        walk(r, glb_ren.mat4_identity())

    return all_verts, all_tris, node_stats, nan_count


def export_studio_oriented(gltf, bin_data, raw_verts, out_path: Path):
    """Wrap scene in Pet_void_dragon root rotated +90deg around X (snout -> -Z, dorsal -> +Y), scaled 1.5x, Y>=0, Z-centered."""
    g = json.loads(json.dumps(gltf))
    scene_idx = g.get("scene", 0)
    scene = g["scenes"][scene_idx]
    old_roots = list(scene.get("nodes", []))

    # Compute exact bounding box after +90deg X rotation (x' = x, y' = -z, z' = y) and 1.5x scale
    scale = 1.5
    rx = [v[0] * scale for v in raw_verts]
    ry = [-v[2] * scale for v in raw_verts]
    rz = [v[1] * scale for v in raw_verts]

    tx = -0.5 * (min(rx) + max(rx))
    ty = -min(ry)
    tz = -0.5 * (min(rz) + max(rz))

    s45 = math.sin(math.pi / 4.0)
    c45 = math.cos(math.pi / 4.0)

    wrapper_idx = len(g["nodes"])
    g["nodes"].append(
        {
            "name": "Pet_void_dragon",
            "translation": [round(tx, 6), round(ty, 6), round(tz, 6)],
            "rotation": [round(s45, 8), 0.0, 0.0, round(c45, 8)],
            "scale": [scale, scale, scale],
            "children": old_roots,
        }
    )
    scene["nodes"] = [wrapper_idx]

    json_bytes = json.dumps(g, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    bin_padded = bin_data
    while len(bin_padded) % 4 != 0:
        bin_padded += b"\x00"

    total_len = 12 + 8 + len(json_bytes) + (8 + len(bin_padded) if bin_padded else 0)
    out = bytearray()
    out += struct.pack("<4sII", b"glTF", 2, total_len)
    out += struct.pack("<I4s", len(json_bytes), b"JSON")
    out += json_bytes
    if bin_padded:
        out += struct.pack("<I4s", len(bin_padded), b"BIN\x00")
        out += bin_padded
    out_path.write_bytes(bytes(out))


def main():
    raw_gltf, raw_bin, _ = glb_ren.parse_glb(SRC_GLB)
    shutil.copy2(SRC_GLB, RAW_COPY)

    raw_verts, _, _, raw_nan = extract_colors_and_geo(raw_gltf, raw_bin)
    export_studio_oriented(raw_gltf, raw_bin, raw_verts, STUDIO_GLB)

    # Re-parse the exported Studio-ready GLB to verify exact final transform & render it
    studio_gltf, studio_bin, _ = glb_ren.parse_glb(STUDIO_GLB)
    all_verts, all_tris, node_stats, nan_count = extract_colors_and_geo(studio_gltf, studio_bin)
    xs = [v[0] for v in all_verts]
    ys = [v[1] for v in all_verts]
    zs = [v[2] for v in all_verts]
    bbox = ((min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs)))

    print(f"Generator: {studio_gltf.get('asset', {}).get('generator', 'unknown')}")
    print(f"Total vertices: {len(all_verts):,} | Total triangles: {len(all_tris):,} | NaN/Inf: {nan_count + raw_nan}")
    print(f"Studio BBox X: {bbox[0][0]:.3f}..{bbox[0][1]:.3f} (span={bbox[0][1]-bbox[0][0]:.3f})")
    print(f"Studio BBox Y: {bbox[1][0]:.3f}..{bbox[1][1]:.3f} (span={bbox[1][1]-bbox[1][0]:.3f})")
    print(f"Studio BBox Z: {bbox[2][0]:.3f}..{bbox[2][1]:.3f} (span={bbox[2][1]-bbox[2][0]:.3f})")
    print("Studio Parts (Facing -Z Forward, +Y Up):")
    for name, nv, nt, xb, yb, zb in node_stats:
        print(f"  - {name:14s}: {nv:4d}v {nt:4d}t | X=[{xb[0]:5.2f},{xb[1]:5.2f}] Y=[{yb[0]:5.2f},{yb[1]:5.2f}] Z=[{zb[0]:5.2f},{zb[1]:5.2f}]")

    W, H = 1440, 620
    pw = W // 3
    buf = bytearray(W * H * 3)
    for y in range(H):
        t = y / (H - 1)
        r = int(14 * (1 - t) + 34 * t)
        g = int(16 * (1 - t) + 28 * t)
        b = int(34 * (1 - t) + 64 * t)
        row_off = y * W * 3
        for x in range(W):
            i = row_off + x * 3
            if abs(x - pw) < 2 or abs(x - pw * 2) < 2:
                buf[i], buf[i + 1], buf[i + 2] = 95, 115, 165
            else:
                buf[i], buf[i + 1], buf[i + 2] = r, g, b

    cx = (bbox[0][0] + bbox[0][1]) * 0.5
    cy = (bbox[1][0] + bbox[1][1]) * 0.5
    cz = (bbox[2][0] + bbox[2][1]) * 0.5
    target = (cx, cy, cz)

    # Panel 1: 3/4 Front (-X, +Y, -Z) looking toward Head
    glb_ren.render_panel(
        buf, W, H, 0, pw, all_verts, all_tris,
        cam=(cx - 4.8, cy + 2.2, cz - 5.2),
        target=target,
        light=glb_ren.norm((-0.45, 0.78, -0.55)),
        rim=glb_ren.norm((0.6, 0.35, 0.7)),
    )
    # Panel 2: Direct Front (-Z)
    glb_ren.render_panel(
        buf, W, H, pw, pw, all_verts, all_tris,
        cam=(cx, cy + 0.85, cz - 6.2),
        target=target,
        light=glb_ren.norm((-0.3, 0.85, -0.5)),
        rim=glb_ren.norm((0.5, 0.3, 0.8)),
    )
    # Panel 3: Side profile (+X)
    glb_ren.render_panel(
        buf, W, H, pw * 2, pw, all_verts, all_tris,
        cam=(cx + 6.4, cy + 0.65, cz),
        target=target,
        light=glb_ren.norm((0.55, 0.78, -0.35)),
        rim=glb_ren.norm((-0.6, 0.35, 0.6)),
    )

    glb_ren.save_png(OUT_PNG, buf, W, H)
    print(f"Saved {OUT_PNG.name} ({OUT_PNG.stat().st_size:,} bytes), {RAW_COPY.name}, {STUDIO_GLB.name}")


if __name__ == "__main__":
    main()
