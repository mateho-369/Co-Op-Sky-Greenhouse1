#!/usr/bin/env python3
"""Inspect & prepare Night Drake GLB -> Pet_drake.glb (rotated 180 deg around Y to face -Z for Roblox PetManager)."""
from __future__ import annotations

import json
import math
import shutil
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parent.parent
sys.path.insert(0, str(REPO / "assets_export" / "dragon"))
import inspect_and_render_glb as glb_ren

SRC_TXT = REPO / "public" / "assets" / "aistudio" / "pet_night_drake.glb_219b09d5.txt"
RAW_COPY = ROOT / "Night_Drake_Raw.glb"
AISTUDIO_GLB = REPO / "public" / "assets" / "aistudio" / "pet_night_drake.glb"
STUDIO_GLB = ROOT / "Pet_drake.glb"
OUT_PNG = ROOT / "Pet_drake_Preview.png"


def extract_geo(gltf, bin_data):
    nodes = gltf.get("nodes", [])
    meshes = gltf.get("meshes", [])
    materials = gltf.get("materials", [])
    scene_nodes = gltf["scenes"][gltf.get("scene", 0)].get("nodes", [])

    all_verts = []
    all_tris = []
    nan_count = 0

    def walk(nidx, pm):
        nonlocal nan_count
        node = nodes[nidx]
        m = glb_ren.mat4_mul(pm, glb_ren.trs_to_mat4(node))
        if "mesh" in node:
            mesh = meshes[node["mesh"]]
            nname = node.get("name", "")
            for prim in mesh.get("primitives", []):
                pos = glb_ren.read_accessor(gltf, bin_data, prim["attributes"]["POSITION"])
                bv = len(all_verts)
                for p in pos:
                    if any(math.isnan(c) or math.isinf(c) for c in p):
                        nan_count += 1
                    all_verts.append(glb_ren.mat4_transform_pt(m, p))
                idx = glb_ren.read_accessor(gltf, bin_data, prim["indices"]) if "indices" in prim else list(range(len(pos)))
                mi = prim.get("material", None)
                col = (0.20, 0.16, 0.36)
                alpha = 1.0
                emit = 0.0
                if mi is not None and mi < len(materials):
                    mat = materials[mi]
                    mname = mat.get("name", "")
                    if "EyeGlow" in mname:
                        col = (0.72, 0.56, 1.0)
                        emit = 1.0
                    elif "Belly" in mname or "Belly" in nname:
                        col = (0.62, 0.54, 0.78)
                    elif "Horn" in mname:
                        col = (0.42, 0.35, 0.58)
                    elif "WingMembrane" in mname:
                        col = (0.36, 0.24, 0.55)
                    else:
                        col = (0.18, 0.14, 0.32)
                for i in range(0, len(idx) - 2, 3):
                    all_tris.append((bv + idx[i], bv + idx[i + 1], bv + idx[i + 2], col, alpha, emit))
        for ch in node.get("children", []):
            walk(ch, m)

    for r in scene_nodes:
        walk(r, glb_ren.mat4_identity())

    return all_verts, all_tris, nan_count


def export_studio_drake(gltf, bin_data, raw_verts, out_path: Path):
    """Wrap scene in Pet_drake root rotated 180deg around Y (Head +Z -> -Z), scaled 1.2x, Y>=0, X/Z centered."""
    g = json.loads(json.dumps(gltf))
    scene_idx = g.get("scene", 0)
    scene = g["scenes"][scene_idx]
    old_roots = list(scene.get("nodes", []))

    scale = 1.2
    # Rotate 180 deg around Y: (x, y, z) -> (-x, y, -z)
    rx = [-v[0] * scale for v in raw_verts]
    ry = [v[1] * scale for v in raw_verts]
    rz = [-v[2] * scale for v in raw_verts]

    tx = -0.5 * (min(rx) + max(rx))
    ty = -min(ry)
    tz = -0.5 * (min(rz) + max(rz))

    wrapper_idx = len(g["nodes"])
    g["nodes"].append(
        {
            "name": "Pet_drake",
            "translation": [round(tx, 6), round(ty, 6), round(tz, 6)],
            "rotation": [0.0, 1.0, 0.0, 0.0],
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
    raw_gltf, raw_bin, _ = glb_ren.parse_glb(SRC_TXT)
    shutil.copy2(SRC_TXT, RAW_COPY)
    shutil.copy2(SRC_TXT, AISTUDIO_GLB)

    raw_verts, _, raw_nan = extract_geo(raw_gltf, raw_bin)
    export_studio_drake(raw_gltf, raw_bin, raw_verts, STUDIO_GLB)

    sg, sb, _ = glb_ren.parse_glb(STUDIO_GLB)
    verts, tris, nan_count = extract_geo(sg, sb)
    xs = [v[0] for v in verts]
    ys = [v[1] for v in verts]
    zs = [v[2] for v in verts]
    bbox = ((min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs)))

    print(f"Pet_drake.glb: Verts={len(verts):,} | Tris={len(tris):,} | NaN={nan_count + raw_nan} | Images={len(sg.get('images', []))}")
    print(f"Studio BBox X: {bbox[0][0]:.3f}..{bbox[0][1]:.3f} (span={bbox[0][1]-bbox[0][0]:.3f})")
    print(f"Studio BBox Y: {bbox[1][0]:.3f}..{bbox[1][1]:.3f} (span={bbox[1][1]-bbox[1][0]:.3f})")
    print(f"Studio BBox Z: {bbox[2][0]:.3f}..{bbox[2][1]:.3f} (span={bbox[2][1]-bbox[2][0]:.3f})")

    W, H = 1440, 620
    pw = W // 3
    buf = bytearray(W * H * 3)
    for y in range(H):
        t = y / (H - 1)
        r = int(18 * (1 - t) + 34 * t)
        g_c = int(16 * (1 - t) + 28 * t)
        b_c = int(38 * (1 - t) + 66 * t)
        off = y * W * 3
        for x in range(W):
            i = off + x * 3
            if abs(x - pw) < 2 or abs(x - pw * 2) < 2:
                buf[i], buf[i + 1], buf[i + 2] = 110, 95, 175
            else:
                buf[i], buf[i + 1], buf[i + 2] = r, g_c, b_c

    target = ((bbox[0][0] + bbox[0][1]) * 0.5, (bbox[1][0] + bbox[1][1]) * 0.5, (bbox[2][0] + bbox[2][1]) * 0.5)
    glb_ren.render_panel(buf, W, H, 0, pw, verts, tris, cam=(target[0] - 4.2, target[1] + 2.0, target[2] - 4.8), target=target, light=glb_ren.norm((-0.45, 0.78, -0.55)), rim=glb_ren.norm((0.6, 0.35, 0.7)))
    glb_ren.render_panel(buf, W, H, pw, pw, verts, tris, cam=(target[0], target[1] + 0.8, target[2] - 5.5), target=target, light=glb_ren.norm((-0.3, 0.85, -0.5)), rim=glb_ren.norm((0.5, 0.3, 0.8)))
    glb_ren.render_panel(buf, W, H, pw * 2, pw, verts, tris, cam=(target[0] + 5.8, target[1] + 0.7, target[2]), target=target, light=glb_ren.norm((0.55, 0.78, -0.35)), rim=glb_ren.norm((-0.6, 0.35, 0.6)))
    glb_ren.save_png(OUT_PNG, buf, W, H)
    print(f"Saved {STUDIO_GLB.name} ({STUDIO_GLB.stat().st_size:,} bytes) & {OUT_PNG.name}")


if __name__ == "__main__":
    main()
