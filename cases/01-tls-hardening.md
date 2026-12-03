# TLS Hardening & Certificate Remediation

**Context:** Three related pieces of work:
- vulnerability-scan findings on several branch-office Windows servers
- LDAPS certificate validation failures in a client environment
- a client's expiring wildcard certificate

## Root causes

- **SWEET32 kept coming back.** The IIS Crypto *Best Practices* template doesn't disable **Triple DES 168**, so applying the template alone never cleared the finding.
- **LDAPS.**
  - The root CA certificate's validity dates were being confused with the issued certificate's.
  - The issued certificates had **no Subject Alternative Name** entries, which modern clients require.

## What I did

1. **Pre-flight before changing anything.** A read-only check of the enabled protocols and ciphers, active SMB sessions, and certificate bindings ([`Test-TlsPreflight.ps1`](../scripts/Test-TlsPreflight.ps1)).
2. Applied the IIS Crypto template **server by server** and unchecked **3DES by hand** on each one.
3. **Scheduled risky changes.** A file server with active SMB sessions was moved to an after-hours window, because Schannel changes need a reboot and would drop open files.
4. **Wildcard renewal.**
   - Inventoried **every** place the certificate was bound before replacing it: IIS, Exchange, and the firewall's SSL VPN.
   - Exported a PFX for the client's records.

## Outcome

The hardening method and pre-flight were applied. Completion of the file-server window and the LDAPS fix **isn't recorded** in my notes.

## Takeaways

- Vendor templates are a starting point. Verify the scanner's finding is actually gone.
- A wildcard certificate is only as renewed as its least-remembered binding. Inventory first.
- An LDAPS certificate needs a SAN containing the DC's FQDN.
