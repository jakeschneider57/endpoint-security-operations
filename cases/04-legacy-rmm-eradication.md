# Legacy RMM Agent Eradication Across 26 Devices

**Context:** A client fleet taken over from a previous MSP. The old RMM agents (ConnectWise Automate / LabTech, plus remote-access components) were never removed. The fleet is now managed with a different RMM and default-deny application control.

## Problem

An application-control audit export showed **26 devices** generating **7,518 denials**, all from the old agent (`ltsvc.exe`) trying to load `sqlite.interop.dll`.

That meant two things:
- **noise** that buried real alerts
- **risk**: an unmanaged remote-management agent is an open door

## Root cause of failed removals

- The agent has a **watchdog service** (`LTSvcMon`) that restarts the main service (`LTService`) as soon as it stops.
- **Both** services have to be disabled before **either** is stopped.

## What I did

1. **Scoped it from data.** Filtered the audit CSV down to the old agent's files and devices.
2. **Flagged a re-infection risk.** One network probe host could push the agent back onto the LAN.
3. **Ordered the removal** ([`Remove-LegacyRmmAgent.ps1`](../scripts/Remove-LegacyRmmAgent.ps1)):
   1. vendor uninstaller, if present
   2. **disable** both services
   3. kill the processes
   4. delete services, folders, registry keys, scheduled tasks, and firewall rules
   5. re-scan and report what's left
4. **Fixed RMM-runner problems:**
   - `$args` is a reserved PowerShell variable; using it crashed the non-interactive runner.
   - `$ErrorActionPreference = 'Stop'` turned harmless native-command stderr into fatal errors.
   - The RMM marks **any** nonzero exit code as failure.
   
   I rebuilt the script with `Start-Transcript`, `Continue` error handling, and explicit exit codes, then moved the automation to Batch format for the final deployment.

## Outcome

Post-removal scans showed devices **clean**, even where the RMM reported "failed". One leftover process seen in Task Manager at the end was **unconfirmed**.

## Takeaways

- Watchdog services: disable everything first, stop second.
- When an RMM run reports "failed", check the device before trusting the status.
- Removing a previous provider's tooling is a security task, not housekeeping.

RMM scripting notes: [`rmm-script-gotchas.md`](../runbooks/rmm-script-gotchas.md)
