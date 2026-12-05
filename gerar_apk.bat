@echo off
setlocal
cd /d "%~dp0"

echo Este processo incrementa a versao Android e gera o APK assinado,
echo o pacote do atualizador e o manifesto para baixar no celular.
echo.
echo [1/2] Importando, subindo a versao e gerando os arquivos Android...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\build_android.ps1" -BumpVersion
if errorlevel 1 goto build_failed

echo.
echo [2/2] Servindo APK e atualizacao na porta 8071.
echo No celular, abra o endereco de rede mostrado abaixo. Deixe esta janela aberta.
echo Ctrl+C encerra o servidor.
node tools\serve_apk.js 8071
if errorlevel 1 goto server_failed
exit /b 0

:build_failed
echo ERRO ao preparar ou gerar a nova versao Android. Leia as mensagens acima.
pause
exit /b 1

:server_failed
echo ERRO ao iniciar o servidor. Confira se o Node.js esta instalado e se a porta 8071 esta livre.
pause
exit /b 1
