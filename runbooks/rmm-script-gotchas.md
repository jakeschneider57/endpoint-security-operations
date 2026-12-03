# Running PowerShell Safely Through an RMM

RMM script runners are non-interactive, usually run as SYSTEM, and judge success only by exit code.

| Gotcha | Symptom | Fix |
|---|---|---|
| Using `$args` as a variable | Runner crashes or behaves oddly | Never assign to `$args`, `$input`, `$_`, `$PSItem`, `$Error` |
| `$ErrorActionPreference = 'Stop'` | Harmless native stderr (e.g. `sc.exe`) becomes fatal | Use `Continue`, and check `$LASTEXITCODE` explicitly |
| Any nonzero exit = "failed" | Clean devices shown as failed | Decide your own exit codes; `exit 0` when the goal state is reached |
| No output captured | Can't tell what happened | `Start-Transcript` to a file under `C:\ProgramData\<YourFolder>` |
| SYSTEM context | winget, user registry, mapped drives unavailable | Use vendor CLIs (e.g. `OfficeC2RClient.exe`), `HKLM`, UNC paths |
| PowerShell 2.0 on legacy servers | Missing cmdlets, `#Requires` fails | Gate with `Get-Command`, avoid `#Requires`, null-check before `Split-Path` |
| 32-bit runner on 64-bit OS | Wrong registry view / Program Files | Use `$env:windir\sysnative\WindowsPowerShell\v1.0\powershell.exe` or check `[Environment]::Is64BitProcess` |
| Long-running script | Runner timeout | Keep it short, or schedule a task and report back |

Always: test on one device, run with `-WhatIf` where supported, then deploy in rings.
