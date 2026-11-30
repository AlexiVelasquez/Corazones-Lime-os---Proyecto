param(
    [switch]$NoBrowser,
    [switch]$DatabaseOnly
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0

$projectRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
if (-not $DatabaseOnly) {
    & (Join-Path $PSScriptRoot 'iniciar-https.ps1') -NoBrowser:$NoBrowser
    exit
}
$labRoot = Join-Path $projectRoot 'tmp\zap-lab'
$dataRoot = Join-Path $labRoot 'mysql-data'
$phpPath = Join-Path $labRoot 'php\php.exe'
$mysqlBase = 'C:\Program Files\MySQL\MySQL Server 9.7'
$mysqlServer = Join-Path $mysqlBase 'bin\mysqld.exe'
$mysqlClient = Join-Path $mysqlBase 'bin\mysql.exe'
$frontendScript = Join-Path $projectRoot 'portable\servidor.ps1'
$backendRoot = Join-Path $projectRoot 'backend'
$powershellPath = Join-Path $PSHOME 'powershell.exe'
if (-not (Test-Path -LiteralPath $powershellPath -PathType Leaf)) {
    $powershellPath = (Get-Command powershell.exe -ErrorAction Stop).Source
}

function Quote-Argument([string]$Value) {
    if ($Value.Contains('"')) { throw 'Una ruta contiene comillas no admitidas.' }
    return '"' + $Value + '"'
}

function Test-LocalPort([int]$Port) {
    $connection = New-Object Net.Sockets.TcpClient
    try {
        $pending = $connection.BeginConnect('127.0.0.1', $Port, $null, $null)
        if (-not $pending.AsyncWaitHandle.WaitOne(500)) { return $false }
        $connection.EndConnect($pending)
        return $connection.Connected
    } catch { return $false } finally { $connection.Dispose() }
}

function Assert-KnownListener([int]$Port, [string]$Executable, [string]$RequiredPath) {
    $listeners = @(Get-NetTCPConnection -State Listen -LocalPort $Port -ErrorAction Stop)
    if ($listeners.Count -eq 0) { throw "No se pudo identificar quien usa el puerto $Port." }
    $owners = @($listeners | Select-Object -ExpandProperty OwningProcess -Unique)
    if ($owners.Count -ne 1 -or @($listeners | Where-Object { $_.LocalAddress -notin @('127.0.0.1', '::1') }).Count -gt 0) {
        throw "El puerto $Port no pertenece a un unico servicio limitado a loopback. No se detuvo ningun proceso."
    }
    $listenerProcess = Get-CimInstance Win32_Process -Filter "ProcessId=$($owners[0])" -ErrorAction Stop
    $observedExecutable = [string]$listenerProcess.ExecutablePath
    $observedCommand = ([string]$listenerProcess.CommandLine).Replace('/', '\')
    $expectedPath = $RequiredPath.Replace('/', '\')
    if ($observedExecutable -ine $Executable -or $observedCommand.IndexOf($expectedPath, [StringComparison]::OrdinalIgnoreCase) -lt 0) {
        throw "El puerto $Port esta ocupado por un proceso ajeno al laboratorio o no se pudo verificar su comando. No se detuvo ningun proceso."
    }
    return [int]$owners[0]
}

function Wait-LocalPort([int]$Port, [Diagnostics.Process]$StartedProcess, [int]$Seconds = 120) {
    $deadline = [DateTime]::UtcNow.AddSeconds($Seconds)
    do {
        if (Test-LocalPort $Port) { return }
        if ($StartedProcess.HasExited) { throw "El proceso del puerto $Port termino. Revisa los logs en $labRoot." }
        Start-Sleep -Milliseconds 250
    } while ([DateTime]::UtcNow -lt $deadline)
    throw "El puerto $Port no inicio a tiempo. Revisa los logs en $labRoot."
}

function Save-LabPid([string]$Name, [int]$ProcessId) {
    Set-Content -LiteralPath (Join-Path $labRoot $Name) -Value $ProcessId -Encoding ASCII
}

function Get-ApiInstanceStamp([int]$ProcessId) {
    $instance = Get-CimInstance Win32_Process -Filter "ProcessId=$ProcessId" -ErrorAction Stop
    return $instance.CreationDate.ToUniversalTime().ToString('o')
}

function Assert-LabApiInstance([int]$ProcessId) {
    $recordPath = Join-Path $labRoot 'php-instance.json'
    if (-not (Test-Path -LiteralPath $recordPath -PathType Leaf)) {
        throw 'La API existente no tiene registro de arranque de este laboratorio. No se reutilizara ni detendra.'
    }
    $record = Get-Content -LiteralPath $recordPath -Raw | ConvertFrom-Json
    $recordTime = ([datetime]$record.createdUtc).ToUniversalTime().ToString('o')
    if ($record.processId -ne $ProcessId -or $recordTime -ne (Get-ApiInstanceStamp $ProcessId) -or $record.databasePort -ne 13306 -or $record.dataRoot -ine $dataRoot) {
        throw 'No se puede acreditar que la API existente se inicio con la conexion aislada. No se reutilizara ni detendra.'
    }
}

function Assert-LabDatabase {
    $query = "SELECT @@port; SELECT @@datadir; SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='corazones_limenos'; SELECT COUNT(*) FROM corazones_limenos.usuarios WHERE correo IN ('donante@calidad.pe','albergue@calidad.pe','patitas@calidad.pe','renacer@calidad.pe','admin@calidad.pe');"
    $previousErrorMode = $ErrorActionPreference
    try {
        # Windows PowerShell 5 trata incluso avisos de stderr como errores.
        # Conservamos stderr en el log y comprobamos el codigo real del cliente.
        $ErrorActionPreference = 'Continue'
        $rows = @(& $mysqlClient '--no-defaults' '--no-login-paths' '--protocol=TCP' '--host=127.0.0.1' '--port=13306' '--user=root' '--skip-password' '--batch' '--raw' '--skip-column-names' '--connect-timeout=3' "--execute=$query" 2> (Join-Path $labRoot 'mysql-check.err.log'))
        $clientExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousErrorMode
    }
    if ($clientExitCode -ne 0 -or $rows.Count -ne 4) {
        throw 'No se pudo comprobar la base de demostracion existente en 13306. No se importo ni modifico la base.'
    }
    $serverDataRoot = [IO.Path]::GetFullPath(([string]$rows[1]).Replace('/', '\')).TrimEnd('\')
    if ([int]$rows[0] -ne 13306 -or $serverDataRoot -ine $dataRoot.TrimEnd('\') -or [int]$rows[2] -lt 22 -or [int]$rows[3] -ne 5) {
        throw 'La instancia no coincide con el directorio y la base de demostracion del laboratorio. No se modifico ningun dato.'
    }
}

function Start-LabApi {
    # Estas variables se heredan solo durante el arranque de PHP. Se restauran
    # inmediatamente en este lanzador; no se cambian variables de usuario/sistema.
    $connectionVariables = @{
        DB_HOST = '127.0.0.1'
        DB_PORT = '13306'
        DB_NAME = 'corazones_limenos'
        DB_USER = 'root'
        DB_PASSWORD = ''
    }
    $previousVariables = @{}
    try {
        foreach ($name in $connectionVariables.Keys) {
            $previousVariables[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
            [Environment]::SetEnvironmentVariable($name, $connectionVariables[$name], 'Process')
        }
        $arguments = @('-c', (Quote-Argument (Join-Path $labRoot 'php\php.ini')), '-S', '127.0.0.1:8081', '-t', (Quote-Argument $backendRoot))
        return Start-Process -FilePath $phpPath -ArgumentList $arguments -WorkingDirectory $projectRoot -WindowStyle Hidden -PassThru `
            -RedirectStandardOutput (Join-Path $labRoot 'php.out.log') -RedirectStandardError (Join-Path $labRoot 'php.err.log')
    } finally {
        foreach ($name in $previousVariables.Keys) {
            [Environment]::SetEnvironmentVariable($name, $previousVariables[$name], 'Process')
        }
    }
}

try {
    foreach ($requiredFile in @($phpPath, $mysqlServer, $mysqlClient, $frontendScript, (Join-Path $labRoot 'php\php.ini'), (Join-Path $projectRoot 'portable\app\index.html'))) {
        if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
            throw "Falta un archivo del laboratorio preparado: $requiredFile. Este iniciador no descarga ni instala dependencias."
        }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $dataRoot 'mysql.ibd') -PathType Leaf) -or -not (Test-Path -LiteralPath (Join-Path $dataRoot 'corazones_limenos') -PathType Container)) {
        throw "No existe la base del laboratorio en $dataRoot. Este iniciador no inicializa ni importa bases de datos."
    }
    if (Test-Path -LiteralPath (Join-Path $backendRoot 'config.local.php')) {
        throw 'Existe backend/config.local.php, que prevalece sobre la conexion aislada. El laboratorio no lo modifica ni lo usa. Revisa esa configuracion antes de iniciar.'
    }

    # Primero identifica los puertos existentes. Un conflicto detiene el inicio;
    # nunca se termina un proceso para liberar un puerto.
    $mysqlProcessId = 0
    $apiProcessId = 0
    $frontendProcessId = 0
    if (Test-LocalPort 13306) { $mysqlProcessId = Assert-KnownListener 13306 $mysqlServer $dataRoot }
    if (-not $DatabaseOnly -and (Test-LocalPort 8081)) {
        $apiProcessId = Assert-KnownListener 8081 $phpPath $backendRoot
        Assert-LabApiInstance $apiProcessId
    }
    if (-not $DatabaseOnly -and (Test-LocalPort 8080)) { $frontendProcessId = Assert-KnownListener 8080 $powershellPath $frontendScript }

    if ($mysqlProcessId -eq 0) {
        $mysqlArguments = @('--no-defaults', ('--basedir=' + (Quote-Argument $mysqlBase)), ('--datadir=' + (Quote-Argument $dataRoot)), '--bind-address=127.0.0.1', '--port=13306', '--mysqlx=0', ('--pid-file=' + (Quote-Argument (Join-Path $labRoot 'mysql-server.pid'))), ('--log-error=' + (Quote-Argument (Join-Path $labRoot 'mysql.err.log'))))
        $startedDatabase = Start-Process -FilePath $mysqlServer -ArgumentList $mysqlArguments -WorkingDirectory $projectRoot -WindowStyle Hidden -PassThru `
            -RedirectStandardOutput (Join-Path $labRoot 'mysql.out.log') -RedirectStandardError (Join-Path $labRoot 'mysql-console.err.log')
        Save-LabPid 'mysql-process.pid' $startedDatabase.Id
        Wait-LocalPort 13306 $startedDatabase
        $mysqlProcessId = Assert-KnownListener 13306 $mysqlServer $dataRoot
    }
    Assert-LabDatabase
    Save-LabPid 'mysql-process.pid' $mysqlProcessId

    if ($DatabaseOnly) { Write-Host 'MySQL de demostracion listo en 127.0.0.1:13306.'; return }

    if ($apiProcessId -eq 0) {
        $startedApi = Start-LabApi
        Save-LabPid 'php.pid' $startedApi.Id
        Wait-LocalPort 8081 $startedApi 10
        $apiProcessId = Assert-KnownListener 8081 $phpPath $backendRoot
        # Este registro solo se crea despues de un arranque con las variables
        # de conexion de Start-LabApi. La fecha impide aceptar un PID reciclado.
        [pscustomobject]@{
            processId = $apiProcessId
            createdUtc = Get-ApiInstanceStamp $apiProcessId
            databasePort = 13306
            dataRoot = $dataRoot
        } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $labRoot 'php-instance.json') -Encoding UTF8
    }
    $health = Invoke-RestMethod -Uri 'http://127.0.0.1:8081/api.php?action=health' -TimeoutSec 5
    if ($health.ok -ne $true -or $health.database -ne 'corazones_limenos') {
        throw 'La API no supero la comprobacion health. Revisa php.err.log.'
    }
    Save-LabPid 'php.pid' $apiProcessId

    if ($frontendProcessId -eq 0) {
        $frontendArguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Quote-Argument $frontendScript), '-Port', '8080', '-ListenAddress', '127.0.0.1', '-NoBrowser')
        $startedFrontend = Start-Process -FilePath $powershellPath -ArgumentList $frontendArguments -WorkingDirectory $projectRoot -WindowStyle Hidden -PassThru `
            -RedirectStandardOutput (Join-Path $labRoot 'frontend.out.log') -RedirectStandardError (Join-Path $labRoot 'frontend.err.log')
        Save-LabPid 'frontend.pid' $startedFrontend.Id
        Wait-LocalPort 8080 $startedFrontend 10
        $frontendProcessId = Assert-KnownListener 8080 $powershellPath $frontendScript
    }
    $page = Invoke-WebRequest -Uri 'http://127.0.0.1:8080/ingresar' -UseBasicParsing -TimeoutSec 5
    if ($page.StatusCode -ne 200 -or $page.Content -notmatch '<app-root') {
        throw 'El frontend no devolvio la aplicacion esperada.'
    }
    Save-LabPid 'frontend.pid' $frontendProcessId

    Write-Host 'Laboratorio disponible. Los servicios siguen activos al cerrar esta ventana.' -ForegroundColor Green
    Write-Host 'Frontend: http://127.0.0.1:8080/ingresar'
    Write-Host 'API:      http://127.0.0.1:8081/api.php?action=health'
    Write-Host 'MySQL de demostracion: 127.0.0.1:13306 (directorio tmp\zap-lab\mysql-data)'
    Write-Host 'En ZAP usa el proxy 127.0.0.1:8090 y Exploracion manual para capturar el login.'
    Write-Host "PID y logs: $labRoot"
    if (-not $NoBrowser) { Start-Process 'http://127.0.0.1:8080/ingresar' }
} catch {
    Write-Host "No se pudo iniciar el laboratorio: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'No se eliminaron datos ni se detuvieron procesos. Los servicios iniciados antes del error pueden seguir activos.'
    exit 1
}
