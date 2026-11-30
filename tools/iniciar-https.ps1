param([switch]$NoBrowser, [switch]$Background, [switch]$ConfigureCertificate)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$nodeCommand = Get-Command node -ErrorAction SilentlyContinue
if (-not $nodeCommand) { throw 'Instala Node.js y vuelve a abrir este iniciador.' }
$node = $nodeCommand.Source
if (-not (Test-Path -LiteralPath (Join-Path $projectRoot 'portable\app\index.html'))) {
    throw 'Falta portable/app/index.html. Ejecuta npm install y npm run build:portable en el equipo de desarrollo.'
}
& (Join-Path $PSScriptRoot 'preparar-https.ps1')
$certRoot = Join-Path $projectRoot 'tmp\https'
$cert = [Security.Cryptography.X509Certificates.X509Certificate2]::new((Join-Path $certRoot 'localhost.cer'))
try {
    $secret = Import-Clixml -LiteralPath (Join-Path $certRoot 'password.clixml')
    $tlsPassword = ([Net.NetworkCredential]::new('', $secret)).Password
    $privateCert = [Security.Cryptography.X509Certificates.X509Certificate2]::new(
        (Join-Path $certRoot 'localhost.pfx'), $tlsPassword,
        [Security.Cryptography.X509Certificates.X509KeyStorageFlags]::EphemeralKeySet)
    if (-not $privateCert.HasPrivateKey -or $privateCert.Thumbprint -ne $cert.Thumbprint) { throw 'Certificado inconsistente.' }
    $privateCert.Dispose()
} catch {
    throw 'No se pudo abrir el certificado de este usuario/equipo. No copies tmp/https entre equipos. Renombra esa carpeta y ejecuta ABRIR_PAGINA_HTTPS.bat para generar un certificado propio.'
}
$trustStore = [Security.Cryptography.X509Certificates.X509Store]::new('Root', 'CurrentUser')
try {
    $trustStore.Open([Security.Cryptography.X509Certificates.OpenFlags]::ReadOnly)
    $isTrusted = $trustStore.Certificates.Find([Security.Cryptography.X509Certificates.X509FindType]::FindByThumbprint, $cert.Thumbprint, $false).Count -gt 0
} finally { $trustStore.Close() }
if (-not $isTrusted) {
    if ($ConfigureCertificate) {
        Write-Host 'Registrando la confianza del certificado exclusivo para localhost en este usuario de Windows.'
        & (Join-Path $PSScriptRoot 'preparar-https.ps1') -TrustCertificate
    } else {
        throw 'Primero ejecuta CONFIGURAR_HTTPS.bat para confiar en el certificado local. No omitas las advertencias del navegador.'
    }
}
$port = 8443
if ($env:HTTPS_PORT) { $port = [int]$env:HTTPS_PORT }
if ($port -lt 1 -or $port -gt 65535) { throw 'HTTPS_PORT debe estar entre 1 y 65535.' }
$url = "https://localhost:$port/ingresar"
$serverPath = Join-Path $PSScriptRoot 'https-server.mjs'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
function Test-Application {
    $health = Invoke-RestMethod -Uri "https://localhost:$port/api.php?action=health" -TimeoutSec 5
    if ($health.ok -ne $true) { throw 'La API no confirma conexion con MySQL.' }
    $page = Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 5
    if ($page.StatusCode -ne 200) { throw 'La pagina no responde correctamente.' }
}
function Open-Application {
    Write-Host "Pagina lista: $url"
    if (-not $NoBrowser) { Start-Process $url }
}
$listener = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue | Select-Object -First 1
if ($listener) {
    $owner = Get-CimInstance Win32_Process -Filter "ProcessId = $($listener.OwningProcess)"
    if (-not $owner.CommandLine -or $owner.CommandLine.IndexOf($serverPath, [StringComparison]::OrdinalIgnoreCase) -lt 0) {
        throw "El puerto $port pertenece a otro proceso. No se detuvo ningun programa. Revisa el puerto antes de continuar."
    }
    Test-Application
    Write-Host 'Se reutiliza el servidor que ya estaba iniciado.'
    Open-Application
    return
}
$php = 'C:\xampp\php\php.exe'
$phpIni = $null
$databasePort = '3306'
if (-not (Test-Path -LiteralPath $php)) {
    $command = Get-Command php -ErrorAction SilentlyContinue
    if ($command) { $php = $command.Source }
    else {
        $php = Join-Path $projectRoot 'tmp\zap-lab\php\php.exe'
        $phpIni = Join-Path $projectRoot 'tmp\zap-lab\php\php.ini'
        $databasePort = '13306'
        if (-not (Test-Path -LiteralPath $php)) {
            throw 'Falta PHP. Instala XAMPP o agrega PHP con pdo_mysql al PATH. Inicia MySQL, importa database/corazones_limenos.sql y configura backend/config.local.php segun README.md.'
        }
        & (Join-Path $PSScriptRoot 'iniciar-laboratorio-zap.ps1') -DatabaseOnly -NoBrowser
    }
}
if (-not (Test-Path -LiteralPath $php)) { throw 'Se necesita PHP con pdo_mysql y MySQL iniciado.' }
$variables = @{
    PHP_EXECUTABLE = $php
    PHP_INI = $phpIni
    CORAZONES_TLS_PASSWORD = $tlsPassword
    CORAZONES_OPEN_BROWSER = $(if ($NoBrowser -or $Background) { '0' } else { '1' })
    DB_PORT = $(if ($env:DB_PORT) { $env:DB_PORT } else { $databasePort })
}
$previous = @{}
try {
    foreach ($name in $variables.Keys) {
        $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
        [Environment]::SetEnvironmentVariable($name, $variables[$name], 'Process')
    }
    if ($Background) {
        $stdout = Join-Path $certRoot 'servidor.log'
        $stderr = Join-Path $certRoot 'servidor-error.log'
        $serverProcess = Start-Process -FilePath $node -ArgumentList ('"' + $serverPath + '"') -WorkingDirectory $projectRoot -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru
    } else {
        & $node $serverPath
        if ($LASTEXITCODE -ne 0) { throw 'El servidor HTTPS se detuvo con un error.' }
    }
} finally {
    foreach ($name in $previous.Keys) { [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process') }
    $tlsPassword = $null
    $variables.Clear()
}
if ($Background) {
    Write-Host 'Comprobando HTTPS, PHP y MySQL...'
    $ready = $false
    $lastFailure = ''
    $deadline = [DateTime]::UtcNow.AddSeconds(45)
    do {
        $serverProcess.Refresh()
        if ($serverProcess.HasExited) { break }
        try { Test-Application; $ready = $true; break }
        catch { $lastFailure = $_.Exception.Message }
        Start-Sleep -Milliseconds 500
    } while ([DateTime]::UtcNow -lt $deadline)
    if (-not $ready) {
        Write-Host "Detalle: $lastFailure"
        if (Test-Path -LiteralPath $stderr) { Get-Content -LiteralPath $stderr -Tail 12 | Out-Host }
        throw "No se pudo iniciar la pagina. Revisa MySQL y backend/config.local.php. Registro: $stderr"
    }
    Write-Host "Servidor en segundo plano (PID $($serverProcess.Id)). Puedes cerrar esta ventana."
    Open-Application
}
