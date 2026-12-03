<#
.SYNOPSIS
    Read-only pre-flight before TLS/Schannel hardening on a Windows server.

.DESCRIPTION
    Reports:
      - Schannel protocol settings (SSL 2.0/3.0, TLS 1.0/1.1/1.2/1.3)
      - whether Triple DES is still enabled (SWEET32), which some vendor templates leave on
      - .NET strong-crypto settings
      - active SMB sessions (hardening needs a reboot; schedule a window if users are connected)
      - certificates bound to HTTP.sys / IIS, so nothing is missed during a certificate swap
    Makes no changes.

.EXAMPLE
    .\Test-TlsPreflight.ps1
#>
[CmdletBinding()]
param()

$base = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL'

Write-Host "== Protocols (server side)" -ForegroundColor Cyan
foreach ($proto in 'SSL 2.0', 'SSL 3.0', 'TLS 1.0', 'TLS 1.1', 'TLS 1.2', 'TLS 1.3') {
    $key = Join-Path $base "Protocols\$proto\Server"
    $p = Get-ItemProperty $key -ErrorAction SilentlyContinue
    $state = if (-not $p) { 'OS default' }
             elseif ($p.Enabled -eq 0 -or $p.DisabledByDefault -eq 1) { 'Disabled' }
             else { 'Enabled' }
    $risky = $proto -in 'SSL 2.0', 'SSL 3.0', 'TLS 1.0', 'TLS 1.1'
    $color = if ($risky -and $state -ne 'Disabled') { 'Yellow' } else { 'Gray' }
    Write-Host ("  {0,-8} {1}" -f $proto, $state) -ForegroundColor $color
}

Write-Host "`n== Triple DES (SWEET32)" -ForegroundColor Cyan
$des = Get-ItemProperty (Join-Path $base 'Ciphers\Triple DES 168') -ErrorAction SilentlyContinue
if ($des -and $des.Enabled -eq 0) {
    Write-Host "  Triple DES 168 disabled" -ForegroundColor Green
} else {
    Write-Host "  Triple DES 168 NOT explicitly disabled. Templates may leave it on; disable it manually." -ForegroundColor Yellow
}
$suites = Get-TlsCipherSuite -ErrorAction SilentlyContinue | Where-Object Name -match '3DES'
if ($suites) { Write-Host "  3DES cipher suites still offered: $($suites.Name -join ', ')" -ForegroundColor Yellow }

Write-Host "`n== .NET strong crypto" -ForegroundColor Cyan
foreach ($k in 'HKLM:\SOFTWARE\Microsoft\.NETFramework\v4.0.30319', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\.NETFramework\v4.0.30319') {
    $v = Get-ItemProperty $k -ErrorAction SilentlyContinue
    Write-Host ("  {0}: SchUseStrongCrypto={1} SystemDefaultTlsVersions={2}" -f ($k -replace '^HKLM:\\SOFTWARE\\', ''), $v.SchUseStrongCrypto, $v.SystemDefaultTlsVersions)
}

Write-Host "`n== Active SMB sessions" -ForegroundColor Cyan
$sessions = @(Get-SmbSession -ErrorAction SilentlyContinue)
$open = @(Get-SmbOpenFile -ErrorAction SilentlyContinue)
Write-Host ("  {0} session(s), {1} open file(s)" -f $sessions.Count, $open.Count) -ForegroundColor $(if ($open.Count) { 'Yellow' } else { 'Green' })
if ($open.Count) { Write-Host "  Users have files open: schedule the reboot after hours." -ForegroundColor Yellow }

Write-Host "`n== Certificate bindings (HTTP.sys / IIS)" -ForegroundColor Cyan
$bindings = netsh http show sslcert | Select-String 'IP:port|Hostname:port|Certificate Hash'
if ($bindings) { $bindings | ForEach-Object { "  $($_.Line.Trim())" } } else { "  none found" }
Get-ChildItem Cert:\LocalMachine\My | Where-Object { $_.NotAfter -lt (Get-Date).AddDays(60) } |
    ForEach-Object { Write-Host ("  Expiring soon: {0} ({1:yyyy-MM-dd}) {2}" -f $_.Subject, $_.NotAfter, $_.Thumbprint) -ForegroundColor Yellow }

Write-Host "`nNo changes made. Remember: Exchange, RDP, firewalls and VPN appliances may hold their own copy of a certificate." -ForegroundColor DarkGray
