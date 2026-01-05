@echo off
cd /d "%~dp0"
powershell -Command "Start-Process powershell -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File "%~dp0connect_vpn.ps1"' -Verb RunAs"
