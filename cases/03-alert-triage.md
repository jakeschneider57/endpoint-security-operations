# Alert Triage: Three Investigations

## A. An approval request for a file that no longer exists

**Alert:** application control asked to approve an MSIX-related file, but the file wasn't on disk anymore. Could have been malware cleaning up after itself.

**Investigation, in evidence order:**
1. Application-control audit: the **parent process chain**
2. AppX deployment event logs
3. **Sysmon** Event 11 (file create), 23 (file delete), and 26 (file delete detected)
4. Security Event **4688** (process creation, with command line)
5. Browser history, for provenance

**Finding:** the file sat in a Chromium **`scoped_dir`** temporary staging folder, which Edge creates and deletes automatically during installs and updates. **Benign.**

**Deliverable:** a written report with a reusable PowerShell triage section ([`Get-MsixAlertContext.ps1`](../scripts/Get-MsixAlertContext.ps1)).

## B. A security agent stuck on a Mac

**Problem:** an orphaned endpoint-agent install wouldn't uninstall, and blocked reinstalling.

**Root cause, layered:**
- the agent's **system extension** was stuck in *activated waiting for user*
- that pushed the installer into **upgrade mode**, where its pre-install script failed (`PKInstallErrorDomain Code=112`)
- installer files had been saved to an **iCloud-synced** Downloads folder

**What I did:**
- Unloaded LaunchDaemons and LaunchAgents step by step, and removed leftover files.
- Worked through what **System Integrity Protection** allows. I avoided `systemextensionsctl reset`, because it would also wipe the **VPN client's** extensions.
- Built a clean, non-synced install directory and a plain-ASCII arguments file.
- Escalated to the vendor with a complete evidence package and a server-side purge request.

**Outcome:** with the vendor, unresolved at the time of writing.

## C. A USB-C dock's Ethernet adapter looping

**Symptom:** the dock's network adapter disconnected and reconnected over and over.

**Root cause:** the application control's **storage/USB policy** was blocking the device at the driver level.

**Fix:** allow-list the device by **vendor ID / product ID**, not by blanket USB access.

## Takeaways

- Work alerts in **evidence order**: lineage first, then telemetry, then provenance. Don't skip to a verdict.
- On macOS, know which reset commands are global before running them.
- Device control is a likely cause of "hardware" problems on locked-down endpoints.

Triage order: [`alert-triage-order.md`](../runbooks/alert-triage-order.md)
