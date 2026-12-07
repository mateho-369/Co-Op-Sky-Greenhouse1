@echo off
cd /d "%~dp0"
echo ===================================================
echo   Co-Op Sky Greenhouse — Rojo Live Sync (PC)
echo ===================================================
where rojo >nul 2>nul
if %errorlevel%==0 (
  echo [OK] Rojo found! Starting rojo serve default.project.json...
  echo Open Roblox Studio -> Plugins -> Rojo -> Connect!
  rojo serve default.project.json
) else (
  echo [INFO] Rojo CLI was not found on PATH.
  echo Generating standalone SkyGreenhouse.rbxlx so you can open it directly in Roblox Studio...
  node scripts\build-rbxlx.js
  echo.
  echo Opening SkyGreenhouse.rbxlx in Roblox Studio!
  start "" "SkyGreenhouse.rbxlx"
  pause
)
