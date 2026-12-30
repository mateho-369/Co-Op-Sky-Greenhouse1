#!/usr/bin/env bash
# =============================================================================
# Co-Op Sky Greenhouse — headless Blender setup (Step 2)
# -----------------------------------------------------------------------------
# Preferred (normal machine/CI with apt access):
#     sudo apt-get update && sudo apt-get install -y blender
#     blender --version
#
# Sandbox fallback (used in the Arena workspace, where the Debian mirrors are
# unreachable): installs Blender as the official PyPI `bpy` module into a
# throwaway venv at /tmp/blender-venv, plus tiny stub .so files for the
# X11/GL libraries a headless container lacks (libXrender, libXi, libXfixes,
# libxkbcommon, libSM, libICE, libGL). The stubs are never called in
# background mode — they only satisfy the dynamic loader.
#
# Verify afterwards:
#     LD_LIBRARY_PATH=/tmp/xstubs /tmp/blender-venv/bin/python -c \
#       "import bpy; print(bpy.app.version_string)"
# =============================================================================
set -euo pipefail

if command -v blender >/dev/null 2>&1; then
  echo "blender already installed:"; blender --version | head -2; exit 0
fi

echo "== Trying apt (needs network to Debian mirrors) =="
if sudo apt-get update -qq && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq blender; then
  blender --version | head -2; exit 0
fi
echo "apt unavailable — falling back to PyPI bpy module…"

python3 -m venv /tmp/blender-venv
/tmp/blender-venv/bin/pip install -q --upgrade pip
/tmp/blender-venv/bin/pip install -q bpy
mkdir -p /tmp/xstubs/src

python3 - <<'PY'
import subprocess, re, glob, os, json, pathlib
BPY="/tmp/blender-venv/lib/python3.11/site-packages/bpy"
STUBS="/tmp/xstubs"; SRC="/tmp/xstubs/src"
ENV=dict(os.environ, LD_LIBRARY_PATH=STUBS)
REG=pathlib.Path(SRC)/"registry.json"
registry=json.loads(REG.read_text()) if REG.exists() else {}
def save(): REG.write_text(json.dumps(registry,indent=1))
def build(lib):
    syms=sorted(set(registry.get(lib,[])))
    src=f"{SRC}/{lib}.c"
    with open(src,"w") as f:
        if not syms: f.write("int __stub_anchor(void){return 0;}\n")
        for s in syms: f.write("long %s(void){return 0;}\n"%s)
    cmd=["gcc","-shared","-fPIC",f"-Wl,-soname,{lib}","-o",f"{STUBS}/{lib}",src]
    if lib=="libxkbcommon.so.0" and syms:
        vf=f"{SRC}/{lib}.ver"
        with open(vf,"w") as f:
            f.write("V_0.5.0 { global:\n")
            for s in syms: f.write(f" {s};\n")
            f.write("};\n")
        cmd.insert(4,f"-Wl,--version-script={vf}")
    subprocess.run(cmd,check=True)
def owner(sym):
    if sym.startswith("xkb_"): return "libxkbcommon.so.0"
    if sym.startswith("XFixes"): return "libXfixes.so.3"
    if sym.startswith("XRender"): return "libXrender.so.1"
    if sym.startswith("Sm"): return "libSM.so.6"
    if sym.startswith("Ice"): return "libICE.so.6"
    if sym.startswith("XRR"): return "libXrandr.so.2"
    if sym.startswith("Xcursor"): return "libXcursor.so.1"
    if sym.startswith("Xinerama"): return "libXinerama.so.1"
    if sym.startswith("XTest"): return "libXtst.so.6"
    if sym.startswith("wl_"): return "libwayland-client.so.0"
    if sym.startswith("egl"): return "libEGL.so.1"
    if sym.startswith("gl") or sym.startswith("GL"): return "libGL.so.1"
    return "libXi.so.6"  # legacy XInput-era symbols land in the catch-all stub
# seed libGL with every gl* symbol the bundled libs reference
undef=set()
for f in glob.glob(BPY+"/**/*.so*", recursive=True):
    out=subprocess.run(["nm","-D","--undefined-only",f],capture_output=True,text=True).stdout
    for line in out.splitlines():
        p=line.split()
        if len(p)>=2: undef.add(p[-1].split("@")[0])
registry["libGL.so.1"]=sorted(s for s in undef if re.match(r"^gl(X)?[A-Z]", s))
build("libGL.so.1")
for it in range(80):
    r=subprocess.run(["/tmp/blender-venv/bin/python","-c",
                      "import bpy; print('VER:',bpy.app.version_string)"],
                     capture_output=True,text=True,env=ENV)
    if r.returncode==0:
        print("SUCCESS:", r.stdout.strip()); break
    m=re.search(r"([A-Za-z0-9_.-]+\.so[\d.]*): cannot open shared object", r.stderr)
    if m:
        lib=m.group(1); registry.setdefault(lib,[]); build(lib); save(); continue
    m=re.search(r"undefined symbol: (\S+)", r.stderr)
    if m:
        sym=m.group(1); lib=owner(sym)
        if sym not in registry.setdefault(lib,[]):
            registry[lib].append(sym); build(lib); save()
        continue
    print("OTHER ERROR:\n", r.stderr[-1200:]); break
PY

echo "== Verify =="
LD_LIBRARY_PATH=/tmp/xstubs /tmp/blender-venv/bin/python -c \
  "import bpy; print('bpy version:', bpy.app.version_string); print('binary:', bpy.app.binary_path)"
