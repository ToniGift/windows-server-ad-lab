# Windows Server & Active Directory Lab

**Build a Windows domain, administer users and services, then monitor and harden it.**

A hands-on systems administration and defensive cybersecurity portfolio project.
The lab uses disposable virtual machines on an isolated VirtualBox network and
reproducible PowerShell scripts. It is designed for learners, junior system
administrators, SOC analysts and recruiters reviewing practical experience.

**Project status (19 December 2026):** DC01 is operational. Network, domain and
DNS, user and group provisioning, DHCP scope, file permissions and server-side
Group Policy checks have passed. Advanced security auditing is enabled.
A separate 40 GB backup disk is attached; backup execution, client-side
verification, SIEM deployment and hardening remain pending.
The full DC diagnostic has a historical DFSR warning to retest.

[Jump to verified results and screenshots](#verification-and-evidence) ·
[Start the lab](#prerequisites) · [Troubleshooting journal](#troubleshooting-journal)

## Contents

- [What you will learn](#what-you-will-learn)
- [Lab architecture](#lab-architecture)
- [Prerequisites](#prerequisites)
- [Build the administration lab](#build-the-administration-lab)
- [Security monitoring and hardening](#security-monitoring-and-hardening)
- [Verification and evidence](#verification-and-evidence)
- [Troubleshooting journal](#troubleshooting-journal)
- [Repository guide](#repository-guide)

## What you will learn

| Skill | Practical exercise |
| --- | --- |
| Windows Server administration | Deploy Server Core, configure a static IP, troubleshoot services |
| Active Directory and DNS | Create a forest, locate a domain controller, manage OUs and identities |
| Network services | Authorize DHCP, configure a scope, validate client addressing |
| Access control | Implement group-based SMB and NTFS permissions |
| Group Policy | Configure domain account policy and Staff user settings |
| Recoverability | Create and catalogue a system state backup |
| Defensive monitoring | Enable auditing, ingest Security events, build and test detection rules |
| Incident response and hardening | Investigate benign test events, assess exposure and retest |

The key distinction is **configuration versus validation**. A script running
without errors is not enough: verify the resulting state and capture evidence.

## Lab architecture

```mermaid
flowchart LR
  subgraph NET["Isolated VirtualBox network · labnet · 192.168.10.0/24"]
    DC["DC01<br/>Windows Server 2022<br/>192.168.10.10<br/>AD DS · DNS · DHCP · SMB"]
    PC["CLIENT01<br/>Windows 10/11 Pro or Enterprise<br/>DHCP"]
    ELK["ELASTIC01<br/>Ubuntu Server LTS<br/>192.168.10.20<br/>Elastic Stack"]
    PC <-->|"DNS · Kerberos · SMB · Group Policy"| DC
    DC -->|"Elastic Agent · TLS"| ELK
  end
```

| VM | CPU | RAM | Storage | Network | Current state |
| --- | --- | --- | --- | --- | --- |
| DC01 | 2 | 4 GB | 60 GB + 40 GB backup disk | .10 static | Installed, server checks passed |
| CLIENT01 | 2 | 4 GB | 64 GB | DHCP | Planned |
| ELASTIC01 | 2–4 | 8 GB | 80 GB | .20 static | Planned |

- Domain / forest: `lab.local`
- NetBIOS domain: `LAB`
- DHCP clients: `192.168.10.100–192.168.10.150`
- DNS server: `192.168.10.10`
- No default gateway on the isolated adapters.

DC01 combines roles to reduce resource demand in a learning environment; in
production, separate services and provide redundancy. Full details:
[architecture and provisioning](docs/architecture.md).

## Prerequisites

1. Install Oracle VirtualBox on a virtualization-capable host.
2. Obtain legitimate Windows Server 2022 Evaluation, Windows Pro/Enterprise
   client and Ubuntu Server LTS installation media.
3. For DC01 install Server Core (the tested setup) or Desktop Experience.
   Server Core is managed from PowerShell; Desktop Experience is easier for
   local GUI tools. Use an English-language installation for audit labels.
4. Allocate the resources above. A 24–32 GB host is preferable for running
   all guests together. On a smaller host, shut down guests not needed for
   the current phase.
5. For each VM, select **Internal Network** and enter `labnet` under
   VirtualBox Network settings. Make sure the virtual cable is connected.
   Do not bridge the lab to your physical LAN or other environments.
6. Obtain the project files on the host. A terminal on the host can run:

```powershell
git clone https://github.com/ToniGift/windows-server-ad-lab.git
```

   Alternatively use GitHub's Code > Download ZIP. Transfer the folder to
   the VMs using an ISO or a read-only VirtualBox shared folder, then copy
   it locally to `C:\ADLab`. Server Core clipboard and drag-and-drop may
   be unreliable; a read-only share is useful for file transfer.

7. Shut down DC01 cleanly and take a snapshot before promotion. Snapshots
   are rollback points, not substitutes for backups.

> **Safety:** Use only your own isolated lab guests. Never run these scripts
> on a production domain or OT system. Use unique lab-only passwords, do not
> store them in scripts, and keep logs and credentials out of Git.

## Build the administration lab

Run commands in **elevated Windows PowerShell 5.1 inside the indicated VM**,
not the laptop's terminal. Read each script and stop if a command fails.
On a fresh system, follow the order; on an existing DC, skip completed
provisioning and use the read-only verification commands.

### 01 — Static network and hostname (DC01)

```powershell
cd C:\ADLab\scripts\admin
Get-NetAdapter
.\01-network.ps1 -InterfaceAlias Ethernet -IsolatedLab
Restart-Computer
```

Replace Ethernet if your lab adapter has a different name. The script sets
the address, prefix, DNS and hostname. After restart, check:

```powershell
hostname
ipconfig /all
```

Expected: DC01, 192.168.10.10/24, DHCP disabled, internal DNS and no gateway.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Passed — static network and hostname</summary>

The consolidated verification output records PASS for network and name. A dedicated `ipconfig /all` capture remains on the evidence checklist.

![DC01 consolidated verification and audit output](docs/screenshots/dc01-verification.jpg)

</details>
<!-- markdownlint-enable MD033 -->

### 02 — Install Active Directory and DNS (DC01)

```powershell
cd C:\ADLab\scripts\admin
.\02-promote-dc.ps1
```

Privately enter a strong Directory Services Restore Mode (DSRM) password.
The script creates the forest and restarts the server. Sign in as the domain
Administrator, then verify:

```powershell
Get-ADDomain
Resolve-DnsName _ldap._tcp.dc._msdcs.lab.local -Type SRV
dcdiag /test:dns
dcdiag /q
```

Expected: the domain is lab.local, LDAP locator records point to DC01 and DNS
passes. If promotion changes IPv4 DNS to loopback, confirm internal DNS is
healthy and set it back to the planned static address (use the actual
adapter alias):

```powershell
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ServerAddresses 192.168.10.10
```

Do not recreate the forest on later reruns. If a diagnostic fails, investigate
its specific result rather than clearing logs.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Domain and DNS passed; full diagnostic retest pending</summary>

Domain and DNS locator checks passed. Targeted Connectivity, SysVolCheck and NetLogons passed; the earlier full diagnostic reported a DFSREvent failure.

![DC01 targeted diagnostic retest](docs/screenshots/dc01-diagnostic-retest.jpg)

![DC01 consolidated verification and audit output](docs/screenshots/dc01-verification.jpg)

</details>
<!-- markdownlint-enable MD033 -->

### 03 — OUs, groups and sample accounts (DC01)

```powershell
cd C:\ADLab\scripts\admin
.\03-ou-users-groups.ps1
Get-ADOrganizationalUnit -Filter * | Select-Object Name
Get-ADUser -Filter 'SamAccountName -like "lab-*"' | Select-Object Name,Enabled
Get-ADGroupMember Staff
Get-ADGroupMember IT-Admins
```

The sample CSV creates Staff, IT and Servers OUs, Staff and IT-Admins groups,
and fake accounts. Enter a different strong temporary password for each
account (14+ characters with complexity). The accounts are intended to
change their password on first logon. IT-Admins grants share access, not
Domain Admins membership.

If a password error leaves a sample user disabled, explicitly inspect and
repair that exact account before rerunning:

```powershell
Get-ADUser lab-staff02
Set-ADAccountPassword lab-staff02 -Reset -NewPassword (Read-Host -AsSecureString)
Set-ADUser lab-staff02 -ChangePasswordAtLogon $true
Enable-ADAccount lab-staff02
.\03-ou-users-groups.ps1
```

Only enable it after the reset succeeds. Do not reuse actual passwords.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Passed — OUs, groups and users</summary>

All three sample accounts were enabled after resolving the password-policy rejection. The consolidated verification records the group memberships as passed.

![DC01 enabled users and OUs](docs/screenshots/dc01-users-ous.jpg)

![DC01 consolidated verification and audit output](docs/screenshots/dc01-verification.jpg)

</details>
<!-- markdownlint-enable MD033 -->

### 04 — DHCP (DC01)

```powershell
.\04-dhcp.ps1
Get-DhcpServerv4Scope
Get-DhcpServerv4OptionValue -ScopeId 192.168.10.0
```

The scope should be active, lease addresses .100–.150 and supply DC01 as
DNS. No router option is intended. DC01 must be the only DHCP server on
labnet. Confirm an actual lease later from CLIENT01.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Server-side pass — DHCP scope</summary>

The shared verification screenshot shows an active DHCP scope and DNS option passing. A client lease has not yet been tested.

![DC01 consolidated verification and audit output](docs/screenshots/dc01-verification.jpg)

</details>
<!-- markdownlint-enable MD033 -->

### 05 — File sharing and least privilege (DC01)

```powershell
.\05-file-share.ps1
Get-SmbShareAccess -Name LabShare
(Get-Acl C:\LabShare).Access
```

Share path: `\\DC01.lab.local\LabShare`

| Group | Share access | NTFS access |
| --- | --- | --- |
| Staff | Read | Read and execute |
| IT-Admins | Change | Modify |
| Administrators | Full | Full control |
| SYSTEM | N/A | Full control |

Effective access depends on both layers. Validate read-only access for Staff
and read/write access for IT on CLIENT01, including an expected denied write
as Staff. Never weaken permissions to make an expected denial disappear.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Server-side pass — share and NTFS permissions</summary>

The shared verification screenshot shows the share and NTFS group checks passing. Staff and IT access from CLIENT01 remains pending.

![DC01 consolidated verification and audit output](docs/screenshots/dc01-verification.jpg)

</details>
<!-- markdownlint-enable MD033 -->

### 06 — Group Policy (DC01)

```powershell
.\06-gpo.ps1
Get-ADDefaultDomainPasswordPolicy
Get-GPInheritance -Target 'OU=Staff,DC=lab,DC=local'
```

The script configures a 14-character minimum, complexity, password history,
a five-failure lockout threshold, and a Staff-linked user GPO for Control
Panel restrictions and an L: drive logon mapping.

Complete the matching Default Domain Policy settings using GPMC on a
domain-joined management workstation with RSAT when using Server Core
(or locally on a Desktop Experience server). This is necessary for
persistence across policy refreshes. See the [policy guide](docs/admin-policy.md)
for exact values. Verify the policy as a Staff user after joining CLIENT01.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Server-side pass — Group Policy</summary>

The shared verification screenshot shows the domain password policy and Staff GPO passing. Client effective policy and mapped drive testing remain pending.

![DC01 consolidated verification and audit output](docs/screenshots/dc01-verification.jpg)

</details>
<!-- markdownlint-enable MD033 -->

### 07 — System state backup (DC01)

1. Shut down DC01 gracefully. Add a new virtual hard disk using VirtualBox
   Storage settings; do not modify or detach the existing system disk.
2. Boot DC01, inspect the disks with Get-Disk, and initialize **only the new
   empty disk**. Create a formatted NTFS volume, for example E:.
3. Confirm that E: is on the separate disk before running:

```powershell
cd C:\ADLab\scripts\admin
Get-Disk
Get-Volume
.\07-backup.ps1 -BackupTarget 'E:'
wbadmin get versions -backupTarget:E:
```

The script installs Windows Server Backup and initiates a system state
backup. Capture the backup version after it succeeds. A catalog entry is
not proof of a successful restore; restore testing is a separate exercise.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Backup storage attached — backup pending</summary>

`Get-Disk` on DC01 shows Disk 0 (60 GB, MBR) and Disk 1 (40 GB, RAW), both healthy and online. Disk 1 is the new backup disk and is not yet formatted. The previous backup verification failed because `wbadmin.exe` was unavailable. No backup version has been verified.

![DC01 Get-Disk output showing system and separate backup disk](docs/screenshots/dc01-backup-disk.jpg)

</details>
<!-- markdownlint-enable MD033 -->

### 08 — Domain join and client verification (CLIENT01)

Install Windows Pro/Enterprise, name it CLIENT01 and connect its only lab
adapter to labnet. Set IPv4 and DNS to DHCP. Check that the assigned address
is in the DC's scope and DNS points to 192.168.10.10.

```powershell
ipconfig /all
Resolve-DnsName _ldap._tcp.dc._msdcs.lab.local -Type SRV
cd C:\ADLab\scripts\admin
.\08-join-client.ps1 -IsolatedLab
```

Enter authorized domain-join credentials at the local prompt. The client
restarts. Verify the secure channel and domain membership as Administrator:

```powershell
.\verify.ps1 -Client
```

Sign in as a fake Staff account, change its temporary password if prompted,
refresh Group Policy and sign out and back in. As that Staff user:

```powershell
gpupdate /force
gpresult /r /scope user
Get-PSDrive L
cd C:\ADLab\scripts\admin
.\verify.ps1 -StaffUser
```

Test the share using both Staff and IT accounts. Record actual behavior,
not just server configuration.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Pending — client join and access tests</summary>

No live client output yet. Capture domain membership, DHCP lease, Staff/IT access, GPO restrictions and mapped drive after CLIENT01 is installed.

</details>
<!-- markdownlint-enable MD033 -->

## Security monitoring and hardening

### 10 — Enable auditing on DC01

```powershell
cd C:\ADLab\scripts\security
.\10-enable-auditing.ps1
auditpol /get /category:*
```

Audit authentication, user and group management, Kerberos, credential
validation and audit policy changes. Mirror the settings into a dedicated
Domain Controllers OU GPO for durability and verify after policy refresh.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Auditing enabled — event validation pending</summary>

The consolidated screenshot shows selected advanced audit categories configured for success and failure. Event ingestion and effective policy checks remain pending.

![DC01 consolidated verification and audit output](docs/screenshots/dc01-verification.jpg)

</details>
<!-- markdownlint-enable MD033 -->

### Build the SIEM on ELASTIC01

Follow the [Elastic integration guide](docs/elastic-integration.md) to
configure Ubuntu, Elasticsearch, Kibana, Fleet and the Windows Elastic Agent.
Maintain TLS, authentication and isolation; transfer only approved installers.
Check Fleet health and confirm real Windows Security events appear in Discover.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Pending — Elastic Stack</summary>

No live SIEM output yet. Capture Fleet agent health, real Windows Security events in Discover and detection results.

</details>
<!-- markdownlint-enable MD033 -->

### 20 — Generate and investigate benign lab events

Only after client and audit ingestion are ready, run:

```powershell
cd C:\ADLab\scripts\security
.\20-generate-test-events.ps1 -IsolatedLab
```

Follow the manual test prompts for the disposable account. Inspect actual
Security events and test the [detection catalogue](detections/README.md).
The catalogue covers failed logons, account lockouts, account/group changes,
Kerberos service tickets, unusual login times and audit-log clearing.
Complete the [incident report templates](incidents/README.md) with real
observations and limitations; no alert is claimed before validation.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Pending — benign security event investigation</summary>

No live output yet. Capture event IDs, matched alerts and investigation results only after running the tests.

</details>
<!-- markdownlint-enable MD033 -->

### 30 — Active Directory hardening

Take a backup, confirm console recovery access and record the baseline.
Follow [the hardening checklist](hardening/README.md):

```powershell
cd C:\ADLab\hardening
.\30-harden.ps1 -IsolatedLab -WhatIf
```

Review the preview before applying it. Compare baseline and post-change
assessments, and retest authentication, SMB access, Group Policy and
monitoring. Do not automatically remove legitimate accounts or apply
the lab baseline to production.

<!-- markdownlint-disable MD033 -->
<details>
<summary>View actual output — Pending — AD hardening</summary>

No live output yet. Capture baseline and post-change assessment results, with authentication and policy retests.

</details>
<!-- markdownlint-enable MD033 -->

## Verification and evidence

Run the DC verification script after configuring all server-side roles:

```powershell
cd C:\ADLab\scripts\admin
.\verify.ps1 -BackupTarget 'E:'
```

A missing prerequisite should remain a failure or pending item, not be
marked passed. Check any underlying command output when diagnosing failures.

### Observed results — 19 December 2026

| Step | Evidence-based result |
| --- | --- |
| 01 Network | Passed: DC01, static 192.168.10.10/24, DNS and no gateway |
| 02 AD DS / DNS | Domain and DNS passed; targeted Connectivity, SysVolCheck and NetLogons passed |
| 02 Full diagnostic | Historical DFSREvent check failed; full retest pending |
| 03 OUs, groups, users | Passed after temporary-password/account recovery |
| 04 DHCP | Active scope and DNS option passed; client lease pending |
| 05 SMB / NTFS | Server permissions passed; client access pending |
| 06 Policy | Server domain policy and Staff GPO passed; GPMC/client effective policy pending |
| 07 Backup | 40 GB separate disk attached (RAW); format, Windows Server Backup and catalog pending |
| 08 Client join | Pending: CLIENT01 not yet provisioned |
| 10 Advanced auditing | Script ran; audit settings observed, effective policy/event tests pending |
| 20 Event generation, SIEM | Pending |
| 30 Hardening | Pending |

### Screenshot index

Open **View actual output** directly under each task above to see the
recorded screenshots and explanations. The consolidated verification capture
is intentionally reused where a task-specific capture is not yet available.
Pending tasks are marked explicitly, without simulated output.

- [AD accounts and OUs](docs/screenshots/dc01-users-ous.jpg)
- [Consolidated server verification and auditing](docs/screenshots/dc01-verification.jpg)
- [Targeted DC diagnostic retest](docs/screenshots/dc01-diagnostic-retest.jpg)
- [Backup disk provisioning](docs/screenshots/dc01-backup-disk.jpg)

See the [complete evidence checklist](docs/screenshots/README.md). Do not
publish passwords, tokens, private keys, raw logs or identifying host data.

## Troubleshooting journal

| Observed issue | Investigation and result |
| --- | --- |
| Password policy rejected lab-staff02 (1325) | Inspected partially created account, reset password privately and enabled it; user/group check passed on rerun |
| DNS changed after promotion | Restored the planned DC IPv4 DNS address; locator check passed |
| DFSREvent failed during dcdiag | Event 1202 and warning 2212 followed by informational 1206 and 2214; SYSVOL and NETLOGON existed; targeted tests passed. Full retest pending. |
| Backup catalog unavailable | Backup was not attempted; wbadmin was unavailable. A separate 40 GB disk is now attached, healthy, online and RAW. |
| Server Core clipboard / keyboard issues | Used ISO transfer and read-only shared folder; intermittent VirtualBox guest stalls were observed |

For further break-and-fix exercises, see [troubleshooting](troubleshooting.md).
Maintain a journal of symptom, hypothesis, evidence, change and retest.
Do not clear logs simply to obtain a passing result.

## Repository guide

| Location | Purpose |
| --- | --- |
| [scripts/admin](scripts/admin) | Network, domain, account, DHCP, SMB, GPO, backup, client and verification scripts |
| [scripts/security](scripts/security) | Audit configuration and benign event generation |
| [docs](docs) | Architecture, policy, Elastic deployment and screenshots |
| [detections](detections) | KQL detection and correlation guidance |
| [incidents](incidents) | SOC incident report templates |
| [hardening](hardening) | Baseline checklist and hardening script |
| [troubleshooting.md](troubleshooting.md) | Five structured break-and-fix exercises |

### Quality and limitations

PowerShell parser checks passed on Windows PowerShell 5.1 and PowerShell
7.6.9 (12 scripts). GitHub Actions performs static PowerShell and Markdown
linting; see the [initial run](https://github.com/ToniGift/windows-server-ad-lab/actions/runs/50187192162)
and [passing retest](https://github.com/ToniGift/windows-server-ad-lab/actions/runs/50419758301).
Static lint is not functional testing, and this single-controller lab is
not a production deployment model. Results above reflect the actual
guest-console evidence available so far.

## License

[MIT](LICENSE). Use the project to practice, adapt its scripts for your own
isolated lab, and document your own verified outcomes.
