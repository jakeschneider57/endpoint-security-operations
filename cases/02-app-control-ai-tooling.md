# Application Control for AI Tooling

**Context:** A financial-services firm with Entra-joined Windows 11 Enterprise laptops under **ThreatLocker** default-deny application control. Users adopted an AI desktop assistant that runs its own Linux VM on Hyper-V, and that generates and runs Python scripts.

Two problems:
1. The assistant's VM wouldn't start.
2. Its generated Python scripts kept getting blocked, and approvals didn't stick.

## Problem 1: the VM wouldn't start

**Machine A**
- Root cause: ThreatLocker's built-in *Block Hyper-V* and *Deny bcdedit.exe* policies.
- Fix: cleared both, ran `bcdedit /set hypervisorlaunchtype auto`, rebooted.

**Machine B: three layers deep**
1. The same built-in blocks.
2. My own rule-building mistakes, each found and fixed:
   - rules filled in but **never committed**
   - a *Process Path* condition accidentally ANDed into the `vmwp` rule, so it could never match
   - a permit at order `-3` evaluated **after** a deny at `-4`; moved the permit to `-5`
3. Hyper-V-Compute logs showed `HCS_E_HYPERV_NOT_INSTALLED` (`0xC0370103`): the **full Hyper-V feature wasn't installed**. Enabled `Microsoft-Hyper-V-All`.

**Design choice:** I built a custom application definition for `vmcompute`, `vmwp`, `vmconnect`, and `vmms` using **full path + publisher certificate** rules instead of file hashes, so the permits survive Windows updates.

## Problem 2: generated Python kept getting blocked

**Root cause**
- ThreatLocker blocks the interpreted **`.py` file**, not `python.exe`.
- Hash-based approvals can never match scripts that are freshly generated every time.

**What I did**
- Built path- and certificate-based definitions for the interpreter, the standard library, pip directories, and the script directory.
- Fixed the policy placement: above the default workstation policy, with the right parent/child organization scope and *Applies To* set at the group level.
- **Ringfenced `python.exe`** so it can't launch `powershell`, `cmd`, `wscript`, `mshta`, or `rundll32`.
- **Raised the security risk twice, in writing:** permitting execution from user-writable temp paths weakens default-deny. Recommended a dedicated, ACL-protected script directory instead. Delivered the final allowlist only after the client accepted the risk.
- Wrote a troubleshooting report for the client.

## Outcome

The assistant's VM was restored on both machines. Whether the Python approval loop stopped for good is **unconfirmed**.

## Takeaways

- In default-deny, **policy order** and **scope** cause as many failures as missing rules.
- Use certificate + path for anything that updates often; use hashes only for files that never change.
- AI tools that generate code need a governance decision, not just an allow rule. Make the trade-off explicit.

Rule design notes: [`app-control-rule-design.md`](../runbooks/app-control-rule-design.md)
