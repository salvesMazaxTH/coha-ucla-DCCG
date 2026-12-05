@echo off
setlocal
cd /d "%~dp0"
set "GODOT_EXE=%USERPROFILE%\tools\godot\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT_EXE%" set "GODOT_EXE=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT_EXE%" (
    echo Nao encontrei o Godot 4.7.2 neste computador.
    pause
    exit /b 1
)
echo Servidor de partidas UCLA 3 - porta 8072.
echo No mesmo PC: ws://127.0.0.1:8072
echo No celular ou outro PC: ws://IP-DESTE-PC:8072
echo Deixe esta janela aberta durante as partidas. Ctrl+C encerra.
"%GODOT_EXE%" --headless --path "%~dp0." --script scripts/net/match_server.gd -- 8072
pause
