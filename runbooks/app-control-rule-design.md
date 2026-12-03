# Application-Control Rule Design

## Choosing the match type
| Match on | Use for | Breaks when |
|---|---|---|
| **Hash** | Files that never change (a one-off tool) | Any update, or any freshly generated script |
| **Publisher certificate** | Signed software that updates often | The vendor changes signing certificate |
| **Full path** | Files in admin-only locations | Path is user-writable (then it's a bypass) |
| **Certificate + path** | Signed OS/vendor components (e.g. Hyper-V services) | Rarely; the best default for signed software |

Never permit by path alone in a user-writable location (`%TEMP%`, `Downloads`, `AppData`) without understanding that anything dropped there will run.

## Policy order & scope checklist
- [ ] Permit sits **above** (evaluated before) any deny it must override. Check the numeric order.
- [ ] Policy is applied at the right level (global / organization / group / computer) and the child scope inherits it.
- [ ] Rule conditions: every condition is ANDed. An extra condition can make a rule impossible to match.
- [ ] Changes are **saved and deployed**, not just filled in.
- [ ] Test with the audit log open: Execute + Deny, filtered to the device.

## Ringfencing interpreters
When you must permit `python.exe`, `node.exe`, or similar, ringfence them so they can't start:
`powershell.exe`, `pwsh.exe`, `cmd.exe`, `wscript.exe`, `cscript.exe`, `mshta.exe`, `rundll32.exe`, `regsvr32.exe`.
Also restrict their network and file access to what the use case needs.
