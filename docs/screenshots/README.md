# Evidence checklist

The following genuine DC01 console screenshots were captured on 2026-12-19.
They show enabled sample accounts, organizational units and mixed verification
results, plus the new backup disk (the full diagnostic and backup checks are still unresolved).

- [DC01 enabled users and OUs](dc01-users-ous.jpg)
- [DC01 verification and audit output](dc01-verification.jpg)
- [DC01 targeted connectivity, SYSVOL and Netlogon retest](dc01-diagnostic-retest.jpg)
- [DC01 separate 40 GB RAW backup disk](dc01-backup-disk.jpg) — provisioning only, not a backup.

Capture remaining sanitized screenshots locally and add only reviewed files. Do not expose secrets, tokens,
personal details or host network details.

- TODO(Toni) — 01-virtualbox-labnet.png: internal adapter on each guest.
- TODO(Toni) — 02-dc-network.png: DC hostname, IPv4 and DNS.
- TODO(Toni) — 03-ad-domain.png: AD domain and DC health.
- TODO(Toni) — 04-ou-groups-users.png: OUs and fake group memberships.
- TODO(Toni) — 05-dhcp-lease.png: scope and client lease.
- TODO(Toni) — 06-share-acls.png: share and NTFS group permissions.
- TODO(Toni) — 07-gpo.png: GPO links, effective policy and mapped L drive.
- TODO(Toni) — 08-backup.png: system state backup version.
- TODO(Toni) — 09-client-join.png: client domain and gpresult.
- TODO(Toni) — 10-verification.png: DC and client PASS/FAIL results.
- TODO(Toni) — 11-audit-policy.png: advanced audit policy output.
- TODO(Toni) — 12-elastic-agent.png: Fleet healthy agent and data stream.
- TODO(Toni) — 13-detections.png: actual rule matches or documented gaps.
- TODO(Toni) — 14-incidents.png: sanitized timeline and investigation.
- TODO(Toni) — 15-hardening-before.png: baseline assessment.
- TODO(Toni) — 16-hardening-after.png: retest and assessment comparison.
- TODO(Toni) — 17-break-fix.png: before and after each troubleshooting case.
