@echo off
setlocal
cd /d "%~dp0"
set "GODOT_EXE=%USERPROFILE%\tools\godot\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT_EXE%" set "GODOT_EXE=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT_EXE%" (
    echo Nao foi possivel localizar o Godot 4.7.2 neste computador.
    pause
    exit /b 1
)
"%GODOT_EXE%" --path "%~dp0." %*
