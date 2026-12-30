#!/usr/bin/env bash
# Run a bpy build script headlessly with whichever Blender is available.
# Usage:
#   assets/blender_scripts/run_headless.sh assets/blender_scripts/watering_can/build_watering_can.py
# Env vars (e.g. WATERING_CAN_EXPORT_VARIANTS=1) pass through untouched.
set -euo pipefail
SCRIPT="${1:?usage: run_headless.sh <build_script.py>}"

if command -v blender >/dev/null 2>&1; then
  exec blender --background --python "$SCRIPT"
elif [ -x /tmp/blender-venv/bin/python ]; then
  exec env LD_LIBRARY_PATH="/tmp/xstubs${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
    /tmp/blender-venv/bin/python "$SCRIPT"
else
  echo "No headless Blender found. Run: assets/blender_scripts/setup_headless_blender.sh" >&2
  exit 1
fi
