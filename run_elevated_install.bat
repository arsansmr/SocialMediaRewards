@echo off
REM Run the startup task installer with UAC prompt. Right-click and choose "Run as administrator".
SET scriptPath=%~dp0install_startup_tasks.ps1
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','\"%scriptPath%\"' -Verb RunAs -Wait"
pause
