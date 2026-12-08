#!/usr/bin/env python3
"""Render Golden_Watering_Can.obj and Crystal_Sky_Pickaxe.obj side-by-side into Tools_OBJ_Preview.png (Python stdlib only)."""
from __future__ import annotations
import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent
W, H = 1500, 620


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(v):
    m = math.sqrt(dot(v, v)) or 1.0
    return (v[0] / m, v[1] / m, v[2] / m)


def parse_mtl(path: Path):
    mats = {}
    cur = None
    for line in path.read_text(encoding="utf-8").splitlines():
        p = line.split()
        if not p:
            continue
        if p[0] == "newmtl":
            cur = p[1]
            mats[cur] = {"Kd": (0.8, 0.7, 0.3), "d": 1.0, "emit": False}
        elif cur and p[0] == "Kd":
            mats[cur]["Kd"] = (float(p[1]), float(p[2]), float(p[3]))
        elif cur and p[0] == "d":
            mats[cur]["d"] = float(p[1])
        elif cur and p[0] == "Ke":
            mats[cur]["emit"] = True
    return mats


def parse_obj(path: Path):
    verts, faces = [], []
    mats = parse_mtl(path.with_suffix(".mtl"))
    active = ""
    for line in path.read_text(encoding="utf-8").splitlines():
        p = line.split()
        if not p:
            continue
        if p[0] == "v":
            verts.append((float(p[1]), float(p[2]), float(p[3])))
        elif p[0] == "usemtl":
            active = p[1]
        elif p[0] == "f":
            idx = [int(x.split("/")[0]) - 1 for x in p[1:]]
            for i in range(1, len(idx) - 1):
                faces.append((idx[0], idx[i], idx[i + 1], active))
    return verts, faces, mats


def save_png(path: Path, buf: bytearray, width: int, height: int):
    raw = bytearray()
    stride = width * 3
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(buf[start:start + stride])

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def render_model_into_viewport(buf, zbuf, obj_path: Path, vx0: int, vx1: int, cam, target):
    verts, faces, mats = parse_obj(obj_path)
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
    vw = vx1 - vx0
    scale = min((vw - 90) / max(0.01, maxx - minx), (H - 90) / max(0.01, maxy - miny))
    cx = (minx + maxx) * 0.5
    cy = (miny + maxy) * 0.5

    def to_screen(p):
        return (vx0 + vw * 0.5 + (p[0] - cx) * scale, H * 0.5 - (p[1] - cy) * scale, p[2])

    light = norm((-0.45, 0.80, -0.35))
    rim = norm((0.6, 0.35, 0.65))

    for ia, ib, ic, mname in faces:
        va, vb, vc = verts[ia], verts[ib], verts[ic]
        pa, pb, pc = to_screen(proj[ia]), to_screen(proj[ib]), to_screen(proj[ic])
        n = norm(cross(sub(vb, va), sub(vc, va)))
        mat = mats.get(mname, {"Kd": (0.8, 0.7, 0.3), "d": 1.0, "emit": False})
        if mat["emit"]:
            shade = 1.08
        else:
            diff = max(0.0, abs(dot(n, light)))
            r_glow = max(0.0, abs(dot(n, rim))) * 0.20
            shade = 0.38 + 0.64 * diff + r_glow
        kd = mat["Kd"]
        alpha = mat["d"]
        cr = max(0, min(255, int(kd[0] * shade * 255)))
        cg = max(0, min(255, int(kd[1] * shade * 255)))
        cb = max(0, min(255, int(kd[2] * shade * 255)))

        min_px = max(vx0, int(math.floor(min(pa[0], pb[0], pc[0]))))
        max_px = min(vx1 - 1, int(math.ceil(max(pa[0], pb[0], pc[0]))))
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
                    zi = py * W + px
                    if z < zbuf[zi]:
                        zbuf[zi] = z
                        bi = zi * 3
                        if alpha < 0.99:
                            buf[bi] = int(buf[bi] * (1 - alpha) + cr * alpha)
                            buf[bi + 1] = int(buf[bi + 1] * (1 - alpha) + cg * alpha)
                            buf[bi + 2] = int(buf[bi + 2] * (1 - alpha) + cb * alpha)
                        else:
                            buf[bi] = cr
                            buf[bi + 1] = cg
                            buf[bi + 2] = cb
    return len(faces)


def render():
    buf = bytearray(W * H * 3)
    zbuf = [1e9] * (W * H)
    s1, s2 = W // 3, (2 * W) // 3
    for y in range(H):
        t = y / (H - 1)
        r = int(20 * (1 - t) + 46 * t)
        g = int(34 * (1 - t) + 74 * t)
        b = int(36 * (1 - t) + 84 * t)
        row_off = y * W * 3
        for x in range(W):
            i = row_off + x * 3
            if abs(x - s1) <= 1 or abs(x - s2) <= 1:
                buf[i], buf[i + 1], buf[i + 2] = 62, 86, 78
            else:
                buf[i], buf[i + 1], buf[i + 2] = r, g, b

    t1 = render_model_into_viewport(buf, zbuf, ROOT / "Golden_Watering_Can.obj", 0, s1, (3.2, 1.2, -3.1), (0.0, 0.0, -1.0))
    t2 = render_model_into_viewport(buf, zbuf, ROOT / "Crystal_Sky_Pickaxe.obj", s1, s2, (3.8, 1.3, -2.5), (0.0, 0.25, -0.15))
    t3 = render_model_into_viewport(buf, zbuf, ROOT / "Celestial_Sky_Blade.obj", s2, W, (4.2, 2.2, 3.0), (0.0, 1.5, 0.0))

    out = ROOT / "Tools_OBJ_Preview.png"
    save_png(out, buf, W, H)
    print(f"Saved {out.name} ({out.stat().st_size:,} bytes), rendered {t1 + t2 + t3} triangles total.")


if __name__ == "__main__":
    render()
