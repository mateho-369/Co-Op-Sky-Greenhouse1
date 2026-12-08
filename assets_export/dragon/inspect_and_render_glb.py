#!/usr/bin/env python3
"""Inspect public/assets/aistudio/model.glb, check Roblox readiness, and render a multi-view preview PNG."""
from __future__ import annotations

import json
import math
import shutil
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parent.parent
SRC_GLB = REPO / "public" / "assets" / "aistudio" / "model.glb"
COPY_GLB = ROOT / "Selected_Crimson_Dragon.glb"
OUT_PNG = ROOT / "Selected_Dragon_GLB_Preview.png"
STUDIO_GLB = ROOT / "Pet_dragon_Studio_Ready.glb"


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def norm(v):
    m = math.sqrt(dot(v, v)) or 1.0
    return (v[0] / m, v[1] / m, v[2] / m)


def mat4_identity():
    return [
        [1.0, 0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0, 0.0],
        [0.0, 0.0, 1.0, 0.0],
        [0.0, 0.0, 0.0, 1.0],
    ]


def mat4_mul(a, b):
    out = [[0.0] * 4 for _ in range(4)]
    for i in range(4):
        for j in range(4):
            out[i][j] = sum(a[i][k] * b[k][j] for k in range(4))
    return out


def mat4_transform_pt(m, p):
    x, y, z = p
    return (
        m[0][0] * x + m[0][1] * y + m[0][2] * z + m[0][3],
        m[1][0] * x + m[1][1] * y + m[1][2] * z + m[1][3],
        m[2][0] * x + m[2][1] * y + m[2][2] * z + m[2][3],
    )


def trs_to_mat4(node):
    if "matrix" in node:
        cm = node["matrix"]  # column-major 16 floats
        return [[cm[c * 4 + r] for c in range(4)] for r in range(4)]
    tx, ty, tz = node.get("translation", [0.0, 0.0, 0.0])
    qx, qy, qz, qw = node.get("rotation", [0.0, 0.0, 0.0, 1.0])
    sx, sy, sz = node.get("scale", [1.0, 1.0, 1.0])

    xx, yy, zz = qx * qx, qy * qy, qz * qz
    xy, xz, yz = qx * qy, qx * qz, qy * qz
    wx, wy, wz = qw * qx, qw * qy, qw * qz

    r00 = 1.0 - 2.0 * (yy + zz)
    r01 = 2.0 * (xy - wz)
    r02 = 2.0 * (xz + wy)
    r10 = 2.0 * (xy + wz)
    r11 = 1.0 - 2.0 * (xx + zz)
    r12 = 2.0 * (yz - wx)
    r20 = 2.0 * (xz - wy)
    r21 = 2.0 * (yz + wx)
    r22 = 1.0 - 2.0 * (xx + yy)

    return [
        [r00 * sx, r01 * sy, r02 * sz, tx],
        [r10 * sx, r11 * sy, r12 * sz, ty],
        [r20 * sx, r21 * sy, r22 * sz, tz],
        [0.0, 0.0, 0.0, 1.0],
    ]


COMPONENT_STRUCT = {
    5120: ("b", 1),
    5121: ("B", 1),
    5122: ("h", 2),
    5123: ("H", 2),
    5125: ("I", 4),
    5126: ("f", 4),
}

TYPE_COUNT = {
    "SCALAR": 1,
    "VEC2": 2,
    "VEC3": 3,
    "VEC4": 4,
    "MAT2": 4,
    "MAT3": 9,
    "MAT4": 16,
}


def read_accessor(gltf, bin_data, acc_idx):
    acc = gltf["accessors"][acc_idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    base_off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    comp_fmt, comp_size = COMPONENT_STRUCT[acc["componentType"]]
    num_comps = TYPE_COUNT[acc["type"]]
    elem_size = comp_size * num_comps
    stride = bv.get("byteStride", elem_size)
    fmt = "<" + comp_fmt * num_comps
    out = []
    for i in range(acc["count"]):
        off = base_off + i * stride
        vals = struct.unpack_from(fmt, bin_data, off)
        out.append(vals[0] if num_comps == 1 else vals)
    return out


def parse_glb(path: Path):
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from("<4sII", raw, 0)
    if magic != b"glTF" or version != 2:
        raise ValueError(f"Invalid GLB header: {magic!r} v{version}")
    if length != len(raw):
        raise ValueError(f"GLB length mismatch: header={length} actual={len(raw)}")

    off = 12
    gltf = None
    bin_data = b""
    while off < len(raw):
        clen, ctype = struct.unpack_from("<I4s", raw, off)
        off += 8
        cdata = raw[off : off + clen]
        off += clen
        if ctype == b"JSON":
            gltf = json.loads(cdata.decode("utf-8"))
        elif ctype == b"BIN\x00":
            bin_data = cdata
    if gltf is None:
        raise ValueError("Missing JSON chunk in GLB")
    return gltf, bin_data, raw


def build_studio_glb_flipped_minus_z(gltf: dict, bin_data: bytes, out_path: Path):
    """Wrap scene roots in a single Pet_dragon root rotated 180 deg around Y (faces -Z for Roblox)."""
    g = json.loads(json.dumps(gltf))
    scene_idx = g.get("scene", 0)
    scene = g["scenes"][scene_idx]
    old_roots = list(scene.get("nodes", []))

    # Rotate 180 degrees around Y: quat = [0, 1, 0, 0]
    wrapper_idx = len(g["nodes"])
    g["nodes"].append(
        {
            "name": "Pet_dragon",
            "rotation": [0.0, 1.0, 0.0, 0.0],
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


def save_png(path: Path, buf: bytearray, width: int, height: int):
    raw = bytearray()
    stride = width * 3
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(buf[start : start + stride])

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def render_panel(buf, W, H, x0, panel_w, verts, tris, cam, target, light, rim):
    fwd = norm(sub(target, cam))
    right = norm(cross(fwd, (0.0, 1.0, 0.0)))
    up = norm(cross(right, fwd))

    proj = []
    for v in verts:
        rel = sub(v, cam)
        proj.append((dot(rel, right), dot(rel, up), dot(rel, fwd)))

    minx = min(p[0] for p in proj)
    maxx = max(p[0] for p in proj)
    miny = min(p[1] for p in proj)
    maxy = max(p[1] for p in proj)
    scale = min((panel_w - 84) / max(0.01, maxx - minx), (H - 96) / max(0.01, maxy - miny))
    cx = (minx + maxx) * 0.5
    cy = (miny + maxy) * 0.5

    def to_screen(p):
        return (x0 + panel_w * 0.5 + (p[0] - cx) * scale, H * 0.52 - (p[1] - cy) * scale, p[2])

    zbuf = [1e9] * (panel_w * H)

    for ia, ib, ic, col, alpha, emit in tris:
        va, vb, vc = verts[ia], verts[ib], verts[ic]
        pa, pb, pc = to_screen(proj[ia]), to_screen(proj[ib]), to_screen(proj[ic])
        n = norm(cross(sub(vb, va), sub(vc, va)))
        if emit > 0.0:
            shade = 1.15
        else:
            diff = max(0.0, abs(dot(n, light)))
            r_glow = max(0.0, abs(dot(n, rim))) * 0.22
            shade = 0.34 + 0.66 * diff + r_glow

        cr = max(0, min(255, int(col[0] * shade * 255)))
        cg = max(0, min(255, int(col[1] * shade * 255)))
        cb = max(0, min(255, int(col[2] * shade * 255)))

        min_px = max(x0, int(math.floor(min(pa[0], pb[0], pc[0]))))
        max_px = min(x0 + panel_w - 1, int(math.ceil(max(pa[0], pb[0], pc[0]))))
        min_py = max(0, int(math.floor(min(pa[1], pb[1], pc[1]))))
        max_py = min(H - 1, int(math.ceil(max(pa[1], pb[1], pc[1]))))

        denom = (pb[1] - pc[1]) * (pa[0] - pc[0]) + (pc[0] - pb[0]) * (pa[1] - pc[1])
        if abs(denom) < 1e-6:
            continue
        inv_d = 1.0 / denom
        for py in range(min_py, max_py + 1):
            for px in range(min_px, max_px + 1):
                w0 = ((pb[1] - pc[1]) * (px + 0.5 - pc[0]) + (pc[0] - pb[0]) * (py + 0.5 - pc[1])) * inv_d
                w1 = ((pc[1] - pa[1]) * (px + 0.5 - pc[0]) + (pa[0] - pc[0]) * (py + 0.5 - pc[1])) * inv_d
                w2 = 1.0 - w0 - w1
                if w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0:
                    z = w0 * pa[2] + w1 * pb[2] + w2 * pc[2]
                    zi = py * panel_w + (px - x0)
                    if z < zbuf[zi]:
                        zbuf[zi] = z
                        bi = (py * W + px) * 3
                        if alpha < 0.99:
                            buf[bi] = int(buf[bi] * (1.0 - alpha) + cr * alpha)
                            buf[bi + 1] = int(buf[bi + 1] * (1.0 - alpha) + cg * alpha)
                            buf[bi + 2] = int(buf[bi + 2] * (1.0 - alpha) + cb * alpha)
                        else:
                            buf[bi] = cr
                            buf[bi + 1] = cg
                            buf[bi + 2] = cb


def main():
    gltf, bin_data, _ = parse_glb(SRC_GLB)
    shutil.copy2(SRC_GLB, COPY_GLB)
    build_studio_glb_flipped_minus_z(gltf, bin_data, STUDIO_GLB)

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
        m = mat4_mul(parent_m, trs_to_mat4(node))
        if "mesh" in node:
            mesh = meshes[node["mesh"]]
            n_verts = 0
            n_tris = 0
            zs = []
            for prim in mesh.get("primitives", []):
                attrs = prim["attributes"]
                pos = read_accessor(gltf, bin_data, attrs["POSITION"])
                base_v = len(all_verts)
                for p in pos:
                    if any(math.isnan(c) or math.isinf(c) for c in p):
                        nan_count += 1
                    wp = mat4_transform_pt(m, p)
                    all_verts.append(wp)
                    zs.append(wp[2])
                n_verts += len(pos)

                if "indices" in prim:
                    indices = read_accessor(gltf, bin_data, prim["indices"])
                else:
                    indices = list(range(len(pos)))

                mat_idx = prim.get("material", None)
                col = (0.75, 0.3, 0.3)
                alpha = 1.0
                emit = 0.0
                if mat_idx is not None and mat_idx < len(materials):
                    mat = materials[mat_idx]
                    pbr = mat.get("pbrMetallicRoughness", {})
                    bc = pbr.get("baseColorFactor", [0.8, 0.8, 0.8, 1.0])
                    # Convert linear -> approximate sRGB for crisp preview
                    col = tuple(min(1.0, max(0.0, c ** (1.0 / 2.2))) for c in bc[:3])
                    alpha = bc[3] if len(bc) > 3 else 1.0
                    ef = mat.get("emissiveFactor", [0.0, 0.0, 0.0])
                    if sum(ef) > 0.01:
                        emit = 1.0
                        col = tuple(min(1.0, max(col[k], ef[k] ** (1.0 / 2.2))) for k in range(3))

                mode = prim.get("mode", 4)
                if mode == 4:
                    for i in range(0, len(indices) - 2, 3):
                        all_tris.append((base_v + indices[i], base_v + indices[i + 1], base_v + indices[i + 2], col, alpha, emit))
                        n_tris += 1

            node_stats.append((node.get("name", f"node_{nidx}"), n_verts, n_tris, min(zs) if zs else 0.0, max(zs) if zs else 0.0))

        for ch in node.get("children", []):
            walk(ch, m)

    for root_idx in scene_nodes:
        walk(root_idx, mat4_identity())

    xs = [v[0] for v in all_verts]
    ys = [v[1] for v in all_verts]
    zs = [v[2] for v in all_verts]
    bbox = ((min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs)))

    print(f"Generator: {gltf.get('asset', {}).get('generator', 'unknown')}")
    print(f"Total vertices: {len(all_verts):,} | Total triangles: {len(all_tris):,} | NaN/Inf: {nan_count}")
    print(f"World BBox X (width/wingspan): {bbox[0][0]:.3f} .. {bbox[0][1]:.3f} (span={bbox[0][1]-bbox[0][0]:.3f})")
    print(f"World BBox Y (height):         {bbox[1][0]:.3f} .. {bbox[1][1]:.3f} (span={bbox[1][1]-bbox[1][0]:.3f})")
    print(f"World BBox Z (depth):          {bbox[2][0]:.3f} .. {bbox[2][1]:.3f} (span={bbox[2][1]-bbox[2][0]:.3f})")
    print("Parts:")
    for name, nv, nt, zmin, zmax in node_stats:
        print(f"  - {name:16s}: {nv:5d} verts, {nt:5d} tris, Z=[{zmin:6.2f}, {zmax:6.2f}]")
    print("Materials:")
    for m in materials:
        pbr = m.get("pbrMetallicRoughness", {})
        print(f"  - {m.get('name', 'unnamed'):20s}: base={pbr.get('baseColorFactor')} metal={pbr.get('metallicFactor')} rough={pbr.get('roughnessFactor')} alphaMode={m.get('alphaMode', 'OPAQUE')}")

    # Render dual-view studio preview: Left = 3/4 Front-Hero, Right = Side Profile
    W, H = 1280, 640
    half = W // 2
    buf = bytearray(W * H * 3)
    for y in range(H):
        t = y / (H - 1)
        r = int(22 * (1 - t) + 56 * t)
        g = int(34 * (1 - t) + 92 * t)
        b = int(42 * (1 - t) + 114 * t)
        row_off = y * W * 3
        for x in range(W):
            i = row_off + x * 3
            if abs(x - half) < 2:
                buf[i], buf[i + 1], buf[i + 2] = 95, 130, 140
            else:
                buf[i], buf[i + 1], buf[i + 2] = r, g, b

    cx = (bbox[0][0] + bbox[0][1]) * 0.5
    cy = (bbox[1][0] + bbox[1][1]) * 0.5
    cz = (bbox[2][0] + bbox[2][1]) * 0.5
    target = (cx, cy, cz)

    # Note: Head is +Z, Tail is -Z -> 3/4 front view looks from (+X, +Y, +Z)
    render_panel(
        buf, W, H, 0, half, all_verts, all_tris,
        cam=(cx + 6.5, cy + 3.2, cz + 7.5),
        target=target,
        light=norm((0.45, 0.78, 0.55)),
        rim=norm((-0.6, 0.35, -0.7)),
    )
    # Right panel: side profile looking from +X toward head(+Z)/tail(-Z)
    render_panel(
        buf, W, H, half, half, all_verts, all_tris,
        cam=(cx + 10.0, cy + 0.8, cz),
        target=target,
        light=norm((0.55, 0.75, 0.35)),
        rim=norm((-0.6, 0.35, -0.6)),
    )

    save_png(OUT_PNG, buf, W, H)
    print(f"Rendered {OUT_PNG.name} ({OUT_PNG.stat().st_size:,} bytes)")
    print(f"Saved {COPY_GLB.name} ({COPY_GLB.stat().st_size:,} bytes) and {STUDIO_GLB.name} ({STUDIO_GLB.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
