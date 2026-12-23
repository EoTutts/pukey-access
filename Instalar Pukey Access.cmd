@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" %*
set "install_result=%errorlevel%"
if "%install_result%"=="0" (
    echo Instalacao concluida. Abra o jogo pela Steam com o NVDA ativo.
) else (
    echo A instalacao falhou. Consulte a mensagem acima e o README.md.
)
pause
exit /b %install_result%
