#!/usr/bin/env python3
"""Inspect & prepare Elder Crystal Golem GLB -> Boss_crystal_golem.glb (Roblox Boss Arena ready)."""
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

SRC_TXT = REPO / ".aistudio" / "artifacts" / "brain" / "94f15d4b-05a4-492c-aa26-b58170f1a9e9" / ".system_generated" / "logs" / "media" / "step_502_media_0.txt"
RAW_COPY = ROOT / "Elder_Crystal_Golem_Raw.glb"
AISTUDIO_GLB = REPO / "public" / "assets" / "aistudio" / "boss_crystal_golem.glb"
STUDIO_GLB = ROOT / "Boss_crystal_golem.glb"
OUT_PNG = ROOT / "Boss_crystal_golem_Preview.png"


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
            for prim in mesh.get("primitives", []):
                pos = glb_ren.read_accessor(gltf, bin_data, prim["attributes"]["POSITION"])
                bv = len(all_verts)
                for p in pos:
                    if any(math.isnan(c) or math.isinf(c) for c in p):
                        nan_count += 1
                    all_verts.append(glb_ren.mat4_transform_pt(m, p))
                idx = glb_ren.read_accessor(gltf, bin_data, prim["indices"]) if "indices" in prim else list(range(len(pos)))
                mi = prim.get("material", None)
                col = (0.12, 0.16, 0.24)
                alpha = 1.0
                emit = 0.0
                if mi is not None and mi < len(materials):
                    mat = materials[mi]
                    pbr = mat.get("pbrMetallicRoughness", {})
                    bc = pbr.get("baseColorFactor", [0.4, 0.5, 0.6, 1.0])
                    col = tuple(min(1.0, max(0.0, c ** (1.0 / 2.2))) for c in bc[:3])
                    alpha = bc[3] if len(bc) > 3 else 1.0
                    ef = mat.get("emissiveFactor", [0.0, 0.0, 0.0])
                    if sum(ef) > 0.01:
                        emit = 1.0
                        col = tuple(min(1.0, max(col[k], ef[k] ** (1.0 / 2.2))) for k in range(3))
                for i in range(0, len(idx) - 2, 3):
                    all_tris.append((bv + idx[i], bv + idx[i + 1], bv + idx[i + 2], col, alpha, emit))
        for ch in node.get("children", []):
            walk(ch, m)

    for r in scene_nodes:
        walk(r, glb_ren.mat4_identity())

    return all_verts, all_tris, nan_count


def export_studio_golem(gltf, bin_data, raw_verts, out_path: Path):
    """Wrap scene in Boss_crystal_golem root: grounded Y=0, centered X=0 Z=0, facing -Z, scaled 4.0x (~13.8 studs tall)."""
    g = json.loads(json.dumps(gltf))
    scene_idx = g.get("scene", 0)
    scene = g["scenes"][scene_idx]
    old_roots = list(scene.get("nodes", []))

    scale = 4.0
    xs = [v[0] * scale for v in raw_verts]
    ys = [v[1] * scale for v in raw_verts]
    zs = [v[2] * scale for v in raw_verts]

    tx = -0.5 * (min(xs) + max(xs))
    ty = -min(ys)
    tz = -0.5 * (min(zs) + max(zs))

    wrapper_idx = len(g["nodes"])
    g["nodes"].append(
        {
            "name": "Boss_crystal_golem",
            "translation": [round(tx, 6), round(ty, 6), round(tz, 6)],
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
    export_studio_golem(raw_gltf, raw_bin, raw_verts, STUDIO_GLB)

    sg, sb, _ = glb_ren.parse_glb(STUDIO_GLB)
    verts, tris, nan_count = extract_geo(sg, sb)
    xs = [v[0] for v in verts]
    ys = [v[1] for v in verts]
    zs = [v[2] for v in verts]
    bbox = ((min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs)))

    print(f"Boss_crystal_golem.glb: Verts={len(verts):,} | Tris={len(tris):,} | NaN={nan_count + raw_nan}")
    print(f"Studio BBox X: {bbox[0][0]:.3f}..{bbox[0][1]:.3f} (span={bbox[0][1]-bbox[0][0]:.3f})")
    print(f"Studio BBox Y: {bbox[1][0]:.3f}..{bbox[1][1]:.3f} (span={bbox[1][1]-bbox[1][0]:.3f})")
    print(f"Studio BBox Z: {bbox[2][0]:.3f}..{bbox[2][1]:.3f} (span={bbox[2][1]-bbox[2][0]:.3f})")

    # 3-panel inspection preview: 3/4 Front (-Z), Direct Front (-Z), Side (+X)
    W, H = 1440, 620
    pw = W // 3
    buf = bytearray(W * H * 3)
    for y in range(H):
        t = y / (H - 1)
        r = int(16 * (1 - t) + 28 * t)
        g_c = int(22 * (1 - t) + 46 * t)
        b_c = int(34 * (1 - t) + 68 * t)
        off = y * W * 3
        for x in range(W):
            i = off + x * 3
            if abs(x - pw) < 2 or abs(x - pw * 2) < 2:
                buf[i], buf[i + 1], buf[i + 2] = 75, 165, 200
            else:
                buf[i], buf[i + 1], buf[i + 2] = r, g_c, b_c

    target = ((bbox[0][0] + bbox[0][1]) * 0.5, (bbox[1][0] + bbox[1][1]) * 0.5, (bbox[2][0] + bbox[2][1]) * 0.5)
    glb_ren.render_panel(buf, W, H, 0, pw, verts, tris, cam=(target[0] - 12.0, target[1] + 5.0, target[2] - 15.0), target=target, light=glb_ren.norm((-0.45, 0.78, -0.55)), rim=glb_ren.norm((0.6, 0.35, 0.7)))
    glb_ren.render_panel(buf, W, H, pw, pw, verts, tris, cam=(target[0], target[1] + 1.5, target[2] - 18.0), target=target, light=glb_ren.norm((-0.25, 0.85, -0.5)), rim=glb_ren.norm((0.5, 0.3, 0.8)))
    glb_ren.render_panel(buf, W, H, pw * 2, pw, verts, tris, cam=(target[0] + 18.0, target[1] + 1.5, target[2]), target=target, light=glb_ren.norm((0.55, 0.78, -0.35)), rim=glb_ren.norm((-0.6, 0.35, 0.6)))
    glb_ren.save_png(OUT_PNG, buf, W, H)
    print(f"Saved {STUDIO_GLB.name} ({STUDIO_GLB.stat().st_size:,} bytes) & {OUT_PNG.name}")


if __name__ == "__main__":
    main()
