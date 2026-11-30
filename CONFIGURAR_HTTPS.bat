@echo off
cd /d "%~dp0"
echo Se confiara en un certificado exclusivo para localhost en el usuario actual de Windows.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\preparar-https.ps1" -TrustCertificate
if errorlevel 1 pause
