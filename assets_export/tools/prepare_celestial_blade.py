#!/usr/bin/env python3
"""Prepare Roblox Studio-ready Tool_CelestialBlade.glb from Celestial_Sky_Blade_Raw.glb."""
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

RAW_GLB = ROOT / "Celestial_Sky_Blade_Raw.glb"
STUDIO_GLB = ROOT / "Tool_CelestialBlade.glb"
AISTUDIO_GLB = REPO / "public" / "assets" / "aistudio" / "celestial_sky_blade.glb"
OUT_PNG = ROOT / "Celestial_Sky_Blade_Preview.png"


def main():
    gltf, bin_data, _ = glb_ren.parse_glb(RAW_GLB)
    shutil.copy2(RAW_GLB, AISTUDIO_GLB)

    g = json.loads(json.dumps(gltf))
    nodes = g.get("nodes", [])
    meshes = g.get("meshes", [])
    materials = g.get("materials", [])

    renamed_handle = False
    renamed_root = False
    for node in nodes:
        if node.get("name") == "Grip_Core":
            node["name"] = "Handle"
            renamed_handle = True
        elif node.get("name") == "Celestial_Sky_Blade":
            node["name"] = "Tool_CelestialBlade"
            renamed_root = True

    # Ensure root scene points cleanly to Tool_CelestialBlade
    scene_idx = g.get("scene", 0)
    scene_nodes = g["scenes"][scene_idx].get("nodes", [])
    if not renamed_root:
        wrapper_idx = len(g["nodes"])
        g["nodes"].append({"name": "Tool_CelestialBlade", "children": list(scene_nodes)})
        g["scenes"][scene_idx]["nodes"] = [wrapper_idx]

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
    STUDIO_GLB.write_bytes(bytes(out))

    # Re-parse Studio GLB and inspect geometry + render preview
    sg, sb, _ = glb_ren.parse_glb(STUDIO_GLB)
    snodes = sg.get("nodes", [])
    smeshes = sg.get("meshes", [])
    smats = sg.get("materials", [])
    sroots = sg["scenes"][sg.get("scene", 0)].get("nodes", [])

    all_verts = []
    all_tris = []
    nan_count = 0

    def walk(nidx, pm):
        nonlocal nan_count
        node = snodes[nidx]
        m = glb_ren.mat4_mul(pm, glb_ren.trs_to_mat4(node))
        if "mesh" in node:
            mesh = smeshes[node["mesh"]]
            for prim in mesh.get("primitives", []):
                pos = glb_ren.read_accessor(sg, sb, prim["attributes"]["POSITION"])
                bv = len(all_verts)
                for p in pos:
                    if any(math.isnan(c) or math.isinf(c) for c in p):
                        nan_count += 1
                    all_verts.append(glb_ren.mat4_transform_pt(m, p))
                idx = glb_ren.read_accessor(sg, sb, prim["indices"]) if "indices" in prim else list(range(len(pos)))
                mi = prim.get("material", None)
                col = (0.85, 0.88, 0.94)
                alpha = 1.0
                emit = 0.0
                if mi is not None and mi < len(smats):
                    mat = smats[mi]
                    mname = mat.get("name", "")
                    pbr = mat.get("pbrMetallicRoughness", {})
                    if "Runes" in mname:
                        col = (0.35, 0.88, 1.0)
                        emit = 1.0
                    elif "baseColorFactor" in pbr:
                        bc = pbr["baseColorFactor"]
                        col = tuple(min(1.0, max(0.0, c ** (1.0 / 2.2))) for c in bc[:3])
                        alpha = bc[3] if len(bc) > 3 else 1.0
                    ef = mat.get("emissiveFactor", [0.0, 0.0, 0.0])
                    if sum(ef) > 0.05:
                        emit = 1.0
                for i in range(0, len(idx) - 2, 3):
                    all_tris.append((bv + idx[i], bv + idx[i + 1], bv + idx[i + 2], col, alpha, emit))
        for ch in node.get("children", []):
            walk(ch, m)

    for r in sroots:
        walk(r, glb_ren.mat4_identity())

    xs = [v[0] for v in all_verts]
    ys = [v[1] for v in all_verts]
    zs = [v[2] for v in all_verts]
    print(f"Tool_CelestialBlade.glb: Handle renamed={renamed_handle}, Root renamed={renamed_root}")
    print(f"Verts={len(all_verts):,} | Tris={len(all_tris):,} | NaN={nan_count} | Images={len(sg.get('images', []))}")
    print(f"BBox X=[{min(xs):.3f}, {max(xs):.3f}] Y=[{min(ys):.3f}, {max(ys):.3f}] Z=[{min(zs):.3f}, {max(zs):.3f}]")

    W, H = 960, 720
    half = W // 2
    buf = bytearray(W * H * 3)
    for y in range(H):
        t = y / (H - 1)
        r = int(218 * (1 - t) + 236 * t)
        g_c = int(225 * (1 - t) + 240 * t)
        b_c = int(235 * (1 - t) + 246 * t)
        off = y * W * 3
        for x in range(W):
            i = off + x * 3
            if abs(x - half) < 2:
                buf[i], buf[i + 1], buf[i + 2] = 180, 192, 210
            else:
                buf[i], buf[i + 1], buf[i + 2] = r, g_c, b_c

    target = ((min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5, (min(zs) + max(zs)) * 0.5)
    glb_ren.render_panel(buf, W, H, 0, half, all_verts, all_tris, cam=(0.0, target[1], 7.5), target=target, light=glb_ren.norm((0.45, 0.78, 0.65)), rim=glb_ren.norm((-0.5, 0.3, -0.7)))
    glb_ren.render_panel(buf, W, H, half, half, all_verts, all_tris, cam=(4.5, target[1] + 0.4, 6.2), target=target, light=glb_ren.norm((0.55, 0.78, 0.45)), rim=glb_ren.norm((-0.6, 0.3, -0.6)))
    glb_ren.save_png(OUT_PNG, buf, W, H)
    print(f"Saved {STUDIO_GLB.name} ({STUDIO_GLB.stat().st_size:,} bytes) & {OUT_PNG.name}")


if __name__ == "__main__":
    main()
