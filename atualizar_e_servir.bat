@echo off
setlocal
cd /d "%~dp0"
set "PWSH="
for /f "delims=" %%I in ('where.exe pwsh.exe 2^>nul') do if not defined PWSH set "PWSH=%%I"
if not defined PWSH if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "PWSH=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined PWSH for /f "delims=" %%I in ('powershell.exe -NoProfile -Command "(Get-AppxPackage -Name 'OpenAI.CodexPrimaryRuntime*' ^| Sort-Object Version -Descending ^| Select-Object -First 1).InstallLocation"') do if exist "%%I\dependencies\native\powershell\pwsh.exe" set "PWSH=%%I\dependencies\native\powershell\pwsh.exe"
if not defined PWSH (
    echo PowerShell 7.4 ou mais novo nao encontrado.
    pause
    exit /b 1
)

if "%UCLA35_NONINTERACTIVE%"=="1" goto noninteractive
"%PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\start_ucla35_online.ps1" -Restart -ConfirmRestart %*
set "result=%ERRORLEVEL%"
pause
exit /b %result%
:noninteractive
"%PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\start_ucla35_online.ps1" -Restart %*
exit /b %ERRORLEVEL%
