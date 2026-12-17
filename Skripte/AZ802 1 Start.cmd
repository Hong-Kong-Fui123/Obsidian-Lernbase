@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0az802-sync.ps1" -Start
pause
