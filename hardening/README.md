# Hardening checklist

Use only in this lab. Do not copy the baseline to production or OT without
compatibility testing and change authorization. Snapshot and back up first.

## Before changes

- [ ] TODO(Toni) — Confirm backups and console access; verify the retained
  built-in domain Administrator (RID 500) is usable.
- [ ] TODO(Toni) — Record direct and recursive Domain Admins membership.
- [ ] TODO(Toni) — Record SMBv1 state and LAN Manager authentication level.
- [ ] TODO(Toni) — Record default domain policy and DC/client health.
- [ ] TODO(Toni) — Run baseline PingCastle health check.

```powershell
Get-SmbServerConfiguration | Select-Object EnableSMB1Protocol
Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\Lsa -Name LmCompatibilityLevel
Get-ADDefaultDomainPasswordPolicy
Get-ADGroupMember 'Domain Admins'
Get-ADGroupMember 'Domain Admins' -Recursive
```

## Apply

- [ ] Run `30-harden.ps1 -IsolatedLab -WhatIf`.
- [ ] Run `30-harden.ps1 -IsolatedLab` on DC01.
- [ ] Review any unexpected direct Domain Admins group members. Confirm
  recovery account access; use `-EnforceMembership` only after review.
- [ ] Mirror LAN Manager authentication level in a domain-linked computer GPO
  (Security Options > Network security: LAN Manager authentication level >
  Send NTLMv2 response only. Refuse LM & NTLM). Apply on client as well.
- [ ] Mirror password/lockout values in Default Domain Policy per
  [admin policy](../docs/admin-policy.md).
- [ ] Reboot if needed, refresh GPO, inspect effective settings and verify
  the client can authenticate and access the share.
- [ ] Review other privileged groups, delegation, stale accounts, patching,
  audit retention and firewall. Never automatically delete unrelated accounts.

This script permits only the built-in Administrator in Domain Admins as a
minimal disposable-lab model. It is not a production privileged-access
model. NTLMv2 remains available; this does not disable all NTLM.

## Before and after with PingCastle

Download PingCastle from its [official site](https://www.pingcastle.com/);
check the publisher, version and current free-use licensing. Do not bundle
the executable. Transfer it into the isolated VM, run as an authorized domain
user, select Health Check for lab.local in its interactive menu, and save
the generated report locally outside Git. Repeat after hardening using the
same software version and scope. Review findings rather than chasing a score.

| Check | Before | After | Evidence |
| --- | --- | --- | --- |
| SMBv1 | TODO(Toni) | TODO(Toni) | TODO(Toni) |
| LAN Manager level | TODO(Toni) | TODO(Toni) | TODO(Toni) |
| Password / lockout | TODO(Toni) | TODO(Toni) | TODO(Toni) |
| Domain Admins | TODO(Toni) | TODO(Toni) | TODO(Toni) |
| PingCastle score and findings | TODO(Toni) | TODO(Toni) | TODO(Toni) |
| DC/client functional verification | TODO(Toni) | TODO(Toni) | TODO(Toni) |

No assessment scores or results have been generated. Retain reports securely
and add only sanitized screenshots. Investigate remaining findings.

