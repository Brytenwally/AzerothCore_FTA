@echo off
rem Double-click this file. It must sit in the AC-FTA folder, next to upload-all.ps1.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0upload-all.ps1"
pause
