param([switch]$NetworkAccess)
$ErrorActionPreference = 'Stop'
if ($NetworkAccess) { Write-Host 'HTTPS local usa localhost. Otro equipo requiere su propio dominio y certificado.' }
& (Join-Path $PSScriptRoot 'iniciar-https.ps1')
