#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if command -v rojo >/dev/null 2>&1; then
  echo "[OK] Building SkyGreenhouse.rbxlx via Rojo..."
  rojo build default.project.json -o SkyGreenhouse.rbxlx
  echo "Tip: Run 'rojo serve default.project.json' for live Studio syncing."
else
  echo "[INFO] Rojo CLI not detected; building SkyGreenhouse.rbxlx via Node builder..."
  node scripts/build-rbxlx.js
fi
