@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0abrir_admin.ps1"
if errorlevel 1 pause
