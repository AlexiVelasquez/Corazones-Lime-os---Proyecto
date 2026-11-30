@echo off
title Corazones Limenos - Version portable
cd /d "%~dp0"
echo Iniciando Corazones Limenos sin instalar Angular...
call "%~dp0..\INICIAR_HTTPS.bat"
if errorlevel 1 (
  echo.
  echo No se pudo iniciar la aplicacion.
  pause
)
