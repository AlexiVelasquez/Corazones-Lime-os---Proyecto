param(
    [string]$ListenAddress = '127.0.0.1',
    [int]$Port = 8081
)

$ErrorActionPreference = 'Stop'
$php = 'C:\xampp\php\php.exe'

if (-not (Test-Path -LiteralPath $php -PathType Leaf)) {
    $phpCommand = Get-Command php -ErrorAction SilentlyContinue
    if ($phpCommand) { $php = $phpCommand.Source }
}

if (-not (Test-Path -LiteralPath $php -PathType Leaf)) {
    Write-Error 'No se encontró PHP. Instala XAMPP o agrega PHP a la variable PATH.'
}

Write-Host "API PHP disponible en http://${ListenAddress}:$Port/api.php" -ForegroundColor Green
Write-Host 'Para detenerla, presiona Ctrl+C.'
& $php -S "${ListenAddress}:$Port" -t $PSScriptRoot

