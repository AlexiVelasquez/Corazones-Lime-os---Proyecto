$ErrorActionPreference = 'Stop'
$php = 'C:\xampp\php\php.exe'

if (-not (Test-Path -LiteralPath $php -PathType Leaf)) {
    $phpCommand = Get-Command php -ErrorAction SilentlyContinue
    if ($phpCommand) { $php = $phpCommand.Source }
}

if (-not (Test-Path -LiteralPath $php -PathType Leaf)) {
    Write-Error 'No se encontró PHP. Instala XAMPP o agrega PHP a la variable PATH.'
}

& $php (Join-Path $PSScriptRoot 'tests\backend_unit_tests.php')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $php -l (Join-Path $PSScriptRoot 'api.php')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $php -l (Join-Path $PSScriptRoot 'domain_rules.php')
exit $LASTEXITCODE

