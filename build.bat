@echo off
title VOID SURVIVOR - Build Windows EXE
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1"
pause
