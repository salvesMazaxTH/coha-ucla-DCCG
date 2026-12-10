@echo off
chcp 65001 >nul
title UCLA - Atualizando o jogo
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\launch_windows.ps1"
