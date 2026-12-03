# Windows 11 STIG on Entra-Joined Laptops

**Context:** A professional association (non-profit) with new Windows 11 laptops that were Entra ID–joined but **not enrolled in Intune**. A third-party assessor handed over a DISA STIG (Windows 11) worksheet with open controls.

## What I did

1. **Split the work by where each control can live:**
   - **Locally enforceable** → a PowerShell remediation script
   - **Intune-only** (Windows Hello TPM enforcement, WDAC) → flagged for cloud management
2. **Built a 17-section remediation script**, run as SYSTEM through the RMM, covering:
   - AutoRun / AutoPlay
   - WinRM Basic authentication
   - event-log ACLs
   - password and lockout policy
   - advanced audit policy
   - SmartScreen
   - Delivery Optimization
   - Bluetooth
   - share ACL audit
   - and more
3. **Produced a 77-control compliance report** mapping each control to: fixed, Intune-dependent, or accepted risk.

## Issues found along the way

**BitLocker PIN kept coming back**
- The script had written BitLocker settings into **both** the registry and the local policy file (`Registry.pol`), so every `gpupdate` re-applied the TPM+PIN requirement.
- Fix: delete `Registry.pol` and add a **TPM-only** protector *before* any `gpupdate`.

**Old password still worked**
- After an admin reset a password in the Microsoft 365 admin center, Windows kept accepting the **cached** old password until the user signed in online.

**Admin tooling**
- Set `LocalAccountTokenFilterPolicy` and the UAC admin prompt behavior so remote administration kept working under the hardened profile.

## Outcome

The client later decided full STIG wasn't required and scoped down to a practical baseline. The final applied baseline is **unconfirmed**.

## Takeaways

- Before scripting, sort controls by where they can actually be enforced.
- Local policy edits are sticky. Know whether you're writing to the registry, `Registry.pol`, or both.
- A compliance report that maps every control is worth as much as the script itself.
