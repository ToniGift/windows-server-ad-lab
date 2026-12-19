# Windows Server and Active Directory Lab

A hands-on, isolated VirtualBox lab for a systems/OT security engineer. Build and
operate a small Windows domain, then collect evidence, investigate and harden it.
DC01 network, domain, user/group provisioning, DHCP, file permissions and
server-side policy checks passed. Targeted SYSVOL/Netlogon retests passed; the historical DFSR event check,
backup and client tests remain outstanding.

## Architecture

```mermaid
flowchart LR
  subgraph labnet["VirtualBox Internal Network: labnet / 192.168.10.0/24"]
    DC["DC01 · Server 2022 Evaluation<br/>192.168.10.10 · AD DS/DNS/DHCP/SMB"]
    PC["CLIENT01 · Windows 10/11 Pro<br/>DHCP · domain member"]
    ELK["ELASTIC01 · Ubuntu<br/>192.168.10.20 · Elastic/Fleet"]
    PC -->|"DNS / Kerberos / SMB"| DC
    DC -->|"Elastic Agent · TLS"| ELK
  end
```

Domain: `lab.local`. See [architecture](docs/architecture.md).

## Tracks

- **Admin:** IPv4, AD DS, DNS, organizational units, group-based authorization,
  DHCP, policy, file shares, client enrollment and recoverability.
- **Security:** advanced auditing, Elastic ingestion, detection, incident
  triage and defensive hardening. No attack or credential-theft code.

## Build order

1. Build the isolated VMs as described in [architecture](docs/architecture.md).
   Copy scripts into the VMs and use elevated Windows PowerShell 5.1.
   Run 01 with the adapter alias and explicit isolation confirmation, e.g.
   `.\01-network.ps1 -InterfaceAlias Ethernet -IsolatedLab`. Supply `-IsolatedLab` to 08 and 20 as well.
2. On the server, run admin scripts 01 and 02; reboot when instructed.
3. Run 03–07 on DC01 in order; align Default Domain Policy in GPMC as
   described in [admin policy](docs/admin-policy.md). Attach a separate backup
   disk before 07.
4. Set client IPv4 and DNS to DHCP, then run 08 on CLIENT01 and reboot.
5. Run `verify.ps1` on DC01 and `verify.ps1 -Client` on CLIENT01.
   Then sign in as a fake Staff user and run `verify.ps1 -StaffUser` without
   elevation for user-policy evidence.
6. Run security script 10 on DC01, install Elastic using
   [integration](docs/elastic-integration.md), and check ingestion.
7. Generate benign events with script 20, validate the
   [detections](detections/README.md) and complete the [incidents](incidents/README.md).
8. Capture baseline hardening assessment, apply
   [hardening](hardening/README.md), verify again and record retest evidence.

## Status

| Script | Written | Tested by me |
| --- | --- | --- |
| admin/01-network.ps1 | yes | passed |
| admin/02-promote-dc.ps1 | yes | domain/DNS passed; full diagnostic failed |
| admin/03-ou-users-groups.ps1 | yes | passed |
| admin/04-dhcp.ps1 | yes | server scope/DNS passed |
| admin/05-file-share.ps1 | yes | server ACL checks passed |
| admin/06-gpo.ps1 | yes | server policy checks passed |
| admin/07-backup.ps1 | yes | no |
| admin/08-join-client.ps1 | yes | no |
| admin/verify.ps1 | yes | ran; mixed results |
| security/10-enable-auditing.ps1 | yes | ran; settings observed |
| security/20-generate-test-events.ps1 | yes | no |
| hardening/30-harden.ps1 | yes | no |

## Validation progress

Baseline recorded 2026-12-19:

| Check | Result |
| --- | --- |
| PowerShell parser (5.1 and 7.6.9) | 12/12 scripts passed; no syntax errors |
| GitHub Actions Markdown lint | Passed on initial run |
| GitHub Actions PowerShell lint | Failed initially; passed after fix |
| DC01 saved VM configuration | 2 vCPUs, 4 GB RAM |
| Isolated internal network | Verified: `labnet`, no NAT or other enabled adapter |
| Offline repository transfer | 36/36 tracked files copied, 0 failures |
| Recovery snapshot | `Before-AD-Setup` created |
| Live network provisioning (01) | Passed after reboot; see results below |
| AD DS and domain DNS (02) | Passed domain creation and DNS diagnostics |
| OU, user and group provisioning (03) | Passed after account recovery |
| DHCP (04) | Active scope and DNS option passed |
| File sharing (05) | SMB and NTFS group checks passed |
| GPO (06) | Domain password policy and Staff GPO passed on DC01 |
| Advanced auditing (10) | Success/failure settings observed in console |
| Full DC diagnostic | `DFSREvent` failed; targeted Connectivity, SysVolCheck and NetLogons passed |
| System state backup (07) | Not run; `wbadmin.exe` absent, separate disk pending |
| Remaining guest verification | Pending |

Initial [CI run](https://github.com/ToniGift/windows-server-ad-lab/actions/runs/50187192162)
flagged BackupTarget in verify.ps1 as unused despite its use inside a script block.
The argument is now constructed before that block. The [retest](https://github.com/ToniGift/windows-server-ad-lab/actions/runs/50419758301)
passed both PowerShell and Markdown lint. The README test table refers only to
guest functional tests, not static checks.

### DC01 network functional test — 2026-12-19

Ran `01-network.ps1 -InterfaceAlias Ethernet -IsolatedLab` in the guest and
restarted. The post-reboot `ipconfig /all` output confirmed the following:

| Expected property | Observed value |
| --- | --- |
| Hostname | `DC01` |
| IPv4 address | `192.168.10.10` (Preferred) |
| Subnet mask | `255.255.255.0` |
| DHCP enabled | No |
| DNS server | `192.168.10.10` |
| Default gateway | None |

Evidence was reviewed from the guest console screenshot. Raw device identifiers
are not published.

### AD DS functional test — 2026-12-19

The promotion script completed its prerequisite checks and created a new forest.
After reboot, `Get-ADDomain` confirmed the following:

| Property | Observed value |
| --- | --- |
| Domain and forest | `lab.local` |
| NetBIOS domain | `LAB` |
| Domain controller | `DC01.lab.local` |
| Connectivity diagnostic | Passed |
| `dcdiag /test:dns` | `lab.local` passed DNS test |

Domain creation and DNS resolution were verified from the guest console. A later
full diagnostic check reported `DFSREvent` warnings/errors within 24 hours.
The event log showed 1202 and 2212 followed by informational 1206 and 2214.
Both SYSVOL and NETLOGON shares were present. Targeted `SysVolCheck`,
`NetLogons` and `Connectivity` tests then passed, consistent with recovery.
The full diagnostic still needs a retest once the historical events age out.
See the [diagnostic retest screenshot](docs/screenshots/dc01-diagnostic-retest.jpg).
After promotion, the IPv4 DNS setting was changed from loopback back to
`192.168.10.10`, and the DNS locator check passed.

### DC01 administration and auditing retest — 2026-12-19

The first run of script 03 stopped with password policy error 1325. A subsequent
automation run prompted for the missing account's temporary password privately;
the OU, group, sample account and membership check subsequently passed. The same
run reported passing server-side checks for DHCP, SMB/NTFS permissions and Group
Policy. Audit output showed success and failure enabled for user account
management, security group management, Kerberos authentication and service ticket
operations, and credential validation. Evidence was reviewed from the actual
console screenshot. Backup and client tests were not performed; the backup
catalog check failed because `wbadmin.exe` was unavailable. Effective client
policy, DHCP leases, share access and audit events still require client testing.

## Operating notes

Run only on disposable lab guests. Use the VirtualBox console, not a remote
session. Take a powered-off snapshot before major changes; snapshots are not
backups. Never use production credentials or connect the lab network to OT.
Do not commit passwords, tokens, raw logs or unsanitized evidence.

Scripts are designed to converge or skip completed work on reruns, not undo
unrelated configuration. On errors, read the error and correct the cause before
rerunning. [Troubleshooting](troubleshooting.md) covers five break/fix cases.

Capture [screenshots](docs/screenshots/README.md) yourself. Sanitized screenshot
publication remains pending. CI performs static lint only, not Windows domain testing.
