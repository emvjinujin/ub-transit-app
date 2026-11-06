@echo off
setlocal
title UB Transit - travel preview
if exist "%USERPROFILE%\flutter\bin\flutter.bat" set "PATH=%USERPROFILE%\flutter\bin;%PATH%"
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter SDK was not found. Add flutter\bin to PATH and try again.
  goto finish
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0prepare-preview.ps1"
if errorlevel 1 goto finish
call dart "%~dp0serve_preview.dart" --preview
:finish
echo.
echo Press any key to close this window.
pause >nul
