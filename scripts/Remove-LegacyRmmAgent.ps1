<#
.SYNOPSIS
    Removes a leftover RMM agent in an order that defeats its watchdog service.

.DESCRIPTION
    Defaults target ConnectWise Automate (LabTech) remnants: LTService + LTSvcMon watchdog.
    Order: vendor uninstaller -> disable ALL services -> stop processes -> delete services,
    folders, registry keys, scheduled tasks, firewall rules -> re-scan.
    The watchdog restarts the main service unless both are disabled before either is stopped.

    Built for non-interactive RMM runners:
      - no use of reserved variables ($args, $input)
      - ErrorActionPreference = Continue (native stderr is not fatal)
      - transcript in C:\ProgramData\RmmCleanup
      - exit 0 when the device ends clean, 1 when remnants remain
    Supports -WhatIf.

.EXAMPLE
    .\Remove-LegacyRmmAgent.ps1 -WhatIf
.EXAMPLE
    .\Remove-LegacyRmmAgent.ps1
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string[]]$ServiceNames = @('LTSvcMon', 'LTService'),
    [string[]]$ProcessNames = @('LTSvcMon', 'LTSVC', 'LTTray'),
    [string[]]$Folders      = @("$env:windir\LTSvc", "$env:windir\LTSVC", "${env:ProgramFiles(x86)}\LabTech Client"),
    [string[]]$RegistryKeys = @('HKLM:\SOFTWARE\LabTech\Service', 'HKLM:\SOFTWARE\WOW6432Node\LabTech\Service'),
    [string]$TaskNamePattern = 'LabTech|LTSvc',
    [string]$FirewallRulePattern = 'LabTech|LTSvc|LTService'
)

$ErrorActionPreference = 'Continue'
$logDir = 'C:\ProgramData\RmmCleanup'
New-Item -ItemType Directory -Path $logDir -Force -WhatIf:$false | Out-Null
Start-Transcript -Path (Join-Path $logDir ("cleanup_{0:yyyyMMdd_HHmmss}.log" -f (Get-Date))) -WhatIf:$false | Out-Null

# 1. Vendor uninstaller, if present
foreach ($u in @("$env:windir\LTSvc\Uninstall.exe", "$env:windir\LTSvc\Agent_Uninstall.exe")) {
    if ((Test-Path $u) -and $PSCmdlet.ShouldProcess($u, 'Run vendor uninstaller')) {
        Start-Process $u -ArgumentList '/s' -Wait -ErrorAction SilentlyContinue
    }
}

# 2. Disable ALL services first (defeats the watchdog)
foreach ($s in $ServiceNames) {
    if ((Get-Service $s -ErrorAction SilentlyContinue) -and $PSCmdlet.ShouldProcess($s, 'Disable service')) {
        sc.exe config $s start= disabled | Out-Null
    }
}

# 3. Stop services and kill processes
foreach ($s in $ServiceNames) {
    if ((Get-Service $s -ErrorAction SilentlyContinue) -and $PSCmdlet.ShouldProcess($s, 'Stop service')) {
        Stop-Service $s -Force -ErrorAction SilentlyContinue
    }
}
foreach ($p in $ProcessNames) {
    $procs = Get-Process -Name $p -ErrorAction SilentlyContinue
    if ($procs -and $PSCmdlet.ShouldProcess($p, 'Stop process')) { $procs | Stop-Process -Force -ErrorAction SilentlyContinue }
}

# 4. Delete services, folders, registry, tasks, firewall rules
foreach ($s in $ServiceNames) {
    if ((Get-Service $s -ErrorAction SilentlyContinue) -and $PSCmdlet.ShouldProcess($s, 'Delete service')) {
        sc.exe delete $s | Out-Null
    }
}
foreach ($f in $Folders) {
    if ((Test-Path $f) -and $PSCmdlet.ShouldProcess($f, 'Delete folder')) {
        Remove-Item $f -Recurse -Force -ErrorAction SilentlyContinue
    }
}
foreach ($k in $RegistryKeys) {
    if ((Test-Path $k) -and $PSCmdlet.ShouldProcess($k, 'Delete registry key')) {
        Remove-Item $k -Recurse -Force -ErrorAction SilentlyContinue
    }
}
Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object TaskName -match $TaskNamePattern | ForEach-Object {
    if ($PSCmdlet.ShouldProcess($_.TaskName, 'Delete scheduled task')) {
        Unregister-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -Confirm:$false -ErrorAction SilentlyContinue
    }
}
Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object DisplayName -match $FirewallRulePattern | ForEach-Object {
    if ($PSCmdlet.ShouldProcess($_.DisplayName, 'Delete firewall rule')) {
        Remove-NetFirewallRule -Name $_.Name -ErrorAction SilentlyContinue
    }
}

# 5. Re-scan
$remaining = @()
$remaining += $ServiceNames | Where-Object { Get-Service $_ -ErrorAction SilentlyContinue } | ForEach-Object { "service:$_" }
$remaining += $ProcessNames | Where-Object { Get-Process -Name $_ -ErrorAction SilentlyContinue } | ForEach-Object { "process:$_" }
$remaining += $Folders      | Where-Object { Test-Path $_ } | ForEach-Object { "folder:$_" }
$remaining += $RegistryKeys | Where-Object { Test-Path $_ } | ForEach-Object { "registry:$_" }

if ($WhatIfPreference) {
    Write-Output "WhatIf run complete. Nothing was changed."
    $code = 0
} elseif ($remaining.Count -eq 0) {
    Write-Output "CLEAN: no remnants found."
    $code = 0
} else {
    Write-Output ("REMNANTS: {0}" -f ($remaining -join '; '))
    $code = 1
}

Stop-Transcript | Out-Null
exit $code
