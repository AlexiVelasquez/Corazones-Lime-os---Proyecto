@echo off
setlocal
cd /d "%~dp0"
echo Iniciando Corazones Limenos con HTTPS...
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\iniciar-https.ps1" -Background -ConfigureCertificate
if errorlevel 1 (
    echo.
    echo No se pudo abrir la pagina. Revisa el mensaje anterior.
    pause
    exit /b 1
)
endlocal
