# Alert Triage Order: "Approve This File" When the File Is Gone

1. **Lineage.** In the application-control audit, which process created or ran the file? What started that process?
2. **Path.** Is it in a known self-cleaning staging location?
   - Chromium/Edge: `...\scoped_dir*\`
   - Windows Update / AppX: `C:\Windows\SoftwareDistribution\`, `...\WindowsApps\`, AppX staging
   - Installers: `%TEMP%\<GUID>\`
3. **AppX logs.** `Microsoft-Windows-AppXDeploymentServer/Operational`: was a package being installed or updated at that time?
4. **Sysmon** (if deployed). Event 1 (process), 11 (file create), 23/26 (file delete) around the timestamp.
5. **Security 4688.** Process creation with the command line (requires command-line auditing).
6. **Provenance.** Browser download history, email attachment, or user action at that moment.
7. **Reputation.** Hash lookup only if you recovered the file or the hash is in the audit.

**Verdict rules**
- Benign: known parent (browser/updater), known staging path, deleted by the same parent.
- Escalate: unknown or script parent (`powershell`, `mshta`, `wscript`), user-writable path, deleted by a different process, or network connections from it.

Script: [`Get-MsixAlertContext.ps1`](../scripts/Get-MsixAlertContext.ps1)
