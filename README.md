# Endpoint Security Operations

Hands-on endpoint security work from an MSP environment: hardening Windows to a baseline, making default-deny application control work with real-world tools (including AI tooling), triaging security alerts, and removing risky leftover agents at fleet scale.

Each case follows the same shape: **context → problem → root cause → what I did → outcome → takeaway.** Open items and unconfirmed outcomes are marked honestly.

> **Confidentiality:** Client names, hostnames, and identifiers are removed. Industries are kept for context only. Scripts are generic; the ones that change anything support `-WhatIf`.

## Cases

| # | Case | Core skills |
|---|---|---|
| 01 | [TLS hardening & certificate remediation](cases/01-tls-hardening.md) | Schannel, IIS Crypto, SWEET32, PKI |
| 02 | [Application control for AI tooling (Hyper-V VM + generated Python)](cases/02-app-control-ai-tooling.md) | ThreatLocker, Hyper-V/HCS, ringfencing |
| 03 | [Alert triage: MSIX request, stuck Mac agent, looping USB dock](cases/03-alert-triage.md) | Process lineage, Sysmon, macOS launchd |
| 04 | [Legacy RMM agent eradication across 26 devices](cases/04-legacy-rmm-eradication.md) | PowerShell/Batch, RMM automation |
| 05 | [Windows 11 STIG on Entra-joined laptops](cases/05-windows11-stig.md) | DISA STIG, BitLocker, local policy |

## Runbooks

- [Application-control rule design (cert + path, not hash)](runbooks/app-control-rule-design.md)
- [Alert triage order for "file not found" approvals](runbooks/alert-triage-order.md)
- [Running PowerShell safely through an RMM](runbooks/rmm-script-gotchas.md)

## Scripts

| Script | Purpose |
|---|---|
| [`Test-TlsPreflight.ps1`](scripts/Test-TlsPreflight.ps1) | Reports enabled protocols/ciphers (incl. 3DES), active SMB sessions, and certificate bindings before hardening. Read-only. |
| [`Remove-LegacyRmmAgent.ps1`](scripts/Remove-LegacyRmmAgent.ps1) | Removes a leftover RMM agent in the order that defeats its watchdog. Supports `-WhatIf`; RMM-friendly exit codes. |
| [`Get-MsixAlertContext.ps1`](scripts/Get-MsixAlertContext.ps1) | Gathers AppX deployment, Sysmon, and 4688 evidence around an application-control alert. Read-only. |

## License

MIT. See [LICENSE](LICENSE).
