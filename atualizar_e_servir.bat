@echo off
setlocal
cd /d "%~dp0"
set "GODOT_EXE=%USERPROFILE%\tools\godot\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT_EXE%" set "GODOT_EXE=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT_EXE%" (
    where godot.cmd >nul 2>nul
    if errorlevel 1 (
        echo ERRO: nao encontrei o Godot 4.7.2.
        pause
        exit /b 1
    )
    set "GODOT_EXE=godot.cmd"
)

echo [1/3] Importando recursos e artes...
"%GODOT_EXE%" --headless --editor --path "%~dp0." --import --quit
if errorlevel 1 goto import_failed

echo [2/3] Exportando o jogo Web...
if not exist build\web mkdir build\web
"%GODOT_EXE%" --headless --path "%~dp0." --export-release Web build/web/index.html
if errorlevel 1 goto export_failed
if not exist build\web\index.html goto export_failed

echo [3/3] Servindo UCLA 3 em http://localhost:8060
echo Deixe esta janela aberta enquanto usar o jogo no navegador. Ctrl+C encerra o servidor.
node tools\serve_web.js 8060
if errorlevel 1 goto server_failed
exit /b 0

:import_failed
echo ERRO ao importar recursos do Godot.
pause
exit /b 1

:export_failed
echo ERRO ao exportar o preset Web. Confira os modelos de exportacao do Godot 4.7.2.
pause
exit /b 1

:server_failed
echo ERRO ao iniciar o servidor Web. Confira se o Node.js esta instalado e se a porta 8060 esta livre.
pause
exit /b 1
