<#
.SYNOPSIS
    Collects evidence around an application-control alert for a file that may no longer exist. Read-only.

.DESCRIPTION
    Given a file name (or part of a path) and the alert time, gathers events from a window around it:
      - AppX deployment logs (package installs/updates)
      - Sysmon 1 / 11 / 23 / 26 (process create, file create, file delete), if Sysmon is installed
      - Security 4688 process creation (needs process-creation auditing)
    and flags known self-cleaning staging locations (Chromium scoped_dir, AppX staging, installer temp).

.EXAMPLE
    .\Get-MsixAlertContext.ps1 -Pattern 'example.msix' -AlertTime '2026-01-15 14:32' -WindowMinutes 10
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Pattern,
    [Parameter(Mandatory)][datetime]$AlertTime,
    [int]$WindowMinutes = 10
)

$start = $AlertTime.AddMinutes(-$WindowMinutes)
$end   = $AlertTime.AddMinutes($WindowMinutes)
$safe  = [regex]::Escape($Pattern)

function Get-Window([string]$Log, [int[]]$Ids) {
    $f = @{ LogName = $Log; StartTime = $start; EndTime = $end }
    if ($Ids) { $f.Id = $Ids }
    Get-WinEvent -FilterHashtable $f -ErrorAction SilentlyContinue
}

$results = @()

foreach ($log in 'Microsoft-Windows-AppXDeploymentServer/Operational', 'Microsoft-Windows-AppXDeployment/Operational') {
    $results += Get-Window $log $null | Select-Object @{n='Source';e={'AppX'}}, TimeCreated, Id,
        @{n='Detail';e={ ($_.Message -split "`n")[0] }}
}

$results += Get-Window 'Microsoft-Windows-Sysmon/Operational' @(1, 11, 23, 26) |
    Where-Object { $_.Message -match $safe -or $_.Message -match 'scoped_dir' } |
    Select-Object @{n='Source';e={"Sysmon $($_.Id)"}}, TimeCreated, Id,
        @{n='Detail';e={ ($_.Message -split "`n" | Where-Object { $_ -match '^(Image|TargetFilename|ParentImage|CommandLine):' }) -join ' | ' }}

$results += Get-Window 'Security' @(4688) |
    Where-Object { $_.Message -match $safe } |
    Select-Object @{n='Source';e={'Security 4688'}}, TimeCreated, Id,
        @{n='Detail';e={ ($_.Message -split "`n" | Where-Object { $_ -match 'New Process Name|Creator Process Name|Process Command Line' }) -join ' | ' }}

$results | Sort-Object TimeCreated | Format-Table -AutoSize -Wrap

$stagingHints = @(
    @{ Match = 'scoped_dir';              Meaning = 'Chromium/Edge temporary staging folder (self-cleaning)' },
    @{ Match = 'WindowsApps|AppxStaging'; Meaning = 'AppX/MSIX package staging' },
    @{ Match = 'SoftwareDistribution';    Meaning = 'Windows Update' },
    @{ Match = '\\Temp\\\{?[0-9A-F-]{36}'; Meaning = 'Installer GUID temp folder' }
)
$text = ($results.Detail -join "`n") + "`n" + $Pattern
foreach ($h in $stagingHints) {
    if ($text -match $h.Match) { Write-Host "Hint: $($h.Meaning)" -ForegroundColor Green }
}
if (-not $results) {
    Write-Warning "No events in the window. Check that Sysmon / 4688 auditing exist, or widen -WindowMinutes."
}
Write-Host "Escalate if the parent is a script host (powershell, mshta, wscript) or the path is user-writable and unexplained." -ForegroundColor DarkGray
