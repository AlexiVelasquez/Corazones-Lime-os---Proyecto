param([switch]$TrustCertificate)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$certRoot = Join-Path $projectRoot 'tmp\https'
New-Item -ItemType Directory -Force -Path $certRoot | Out-Null
$pfxPath = Join-Path $certRoot 'localhost.pfx'
$publicPath = Join-Path $certRoot 'localhost.cer'
$secretPath = Join-Path $certRoot 'password.clixml'
$existingFiles = @($pfxPath, $publicPath, $secretPath | Where-Object { Test-Path -LiteralPath $_ })
if ($existingFiles.Count -gt 0 -and $existingFiles.Count -lt 3) {
    throw 'El certificado local esta incompleto. Renombra tmp/https y ejecuta ABRIR_PAGINA_HTTPS.bat para generar uno nuevo en este equipo.'
}
if (-not (Test-Path -LiteralPath $pfxPath)) {
    $rsa = [Security.Cryptography.RSACng]::new(2048)
    $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=localhost', $rsa, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
    $san = [Security.Cryptography.X509Certificates.SubjectAlternativeNameBuilder]::new()
    $san.AddDnsName('localhost')
    $san.AddIpAddress([Net.IPAddress]::Parse('127.0.0.1'))
    $san.AddIpAddress([Net.IPAddress]::Parse('::1'))
    $request.CertificateExtensions.Add($san.Build())
    $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509BasicConstraintsExtension]::new($false, $false, 0, $true))
    $oids = [Security.Cryptography.OidCollection]::new()
    [void]$oids.Add([Security.Cryptography.Oid]::new('1.3.6.1.5.5.7.3.1'))
    $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509EnhancedKeyUsageExtension]::new($oids, $true))
    $cert = $request.CreateSelfSigned([DateTimeOffset]::Now.AddMinutes(-5), [DateTimeOffset]::Now.AddYears(1))
    $passwordBytes = New-Object byte[] 32
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($passwordBytes)
    $password = [Convert]::ToBase64String($passwordBytes)
    [IO.File]::WriteAllBytes($pfxPath, $cert.Export([Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $password))
    [IO.File]::WriteAllBytes($publicPath, $cert.Export([Security.Cryptography.X509Certificates.X509ContentType]::Cert))
    ConvertTo-SecureString $password -AsPlainText -Force | Export-Clixml -LiteralPath $secretPath
    $rsa.Dispose(); $rng.Dispose(); $cert.Dispose()
}
$publicCert = [Security.Cryptography.X509Certificates.X509Certificate2]::new($publicPath)
if ($publicCert.NotAfter -le [DateTime]::Now) { throw 'El certificado local vencio. Retira sus archivos de tmp\https y genera uno nuevo.' }
Write-Host "Certificado local: $($publicCert.Thumbprint) (solo localhost; vence $($publicCert.NotAfter.ToString('yyyy-MM-dd')))"
if ($TrustCertificate) {
    $trustStore = [Security.Cryptography.X509Certificates.X509Store]::new('Root', 'CurrentUser')
    try {
        $trustStore.Open([Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)
        $trustStore.Add($publicCert)
    } finally { $trustStore.Close() }
    Write-Host 'Certificado de localhost confiable para el usuario actual.'
}
