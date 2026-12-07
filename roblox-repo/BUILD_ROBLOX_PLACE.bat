@echo off
cd /d "%~dp0"
echo ===================================================
echo   Building SkyGreenhouse.rbxlx for Roblox Studio
echo ===================================================
where rojo >nul 2>nul
if %errorlevel%==0 (
  echo [OK] Building with Rojo...
  rojo build default.project.json -o SkyGreenhouse.rbxlx
) else (
  echo [INFO] Building with standalone Studio XML builder...
  node scripts\build-rbxlx.js
)
echo [DONE] Double-click SkyGreenhouse.rbxlx or press Enter to launch in Roblox Studio!
pause
start "" "SkyGreenhouse.rbxlx"
