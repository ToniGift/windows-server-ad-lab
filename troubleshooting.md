# Troubleshooting — break and fix

All cases are planned exercises, not observed results. Use the VM console.
Record actual command output and before/after screenshots: TODO(Toni).
Only introduce one change at a time; restore it promptly.

## 1. Client cannot find the domain

**Symptom:** domain join cannot locate lab.local.

**Cause:** client's DNS points somewhere other than DC01.

**Commands used:**

```powershell
ipconfig /all
nslookup lab.local
nslookup -type=SRV _ldap._tcp.dc._msdcs.lab.local 192.168.10.10
# On DC01:
dcdiag /test:dns
```

The DNS server should be DC01; SRV records should identify the domain
controller. DNS failures may show timeout or nonexistent domain, and dcdiag
may list failing tests.

**Fix:** restore DHCP DNS option 6 to 192.168.10.10; on client:

```powershell
ipconfig /renew
ipconfig /flushdns
```

Verify SRV record resolution and retry join.

**Lesson:** AD relies on internal DNS, not public resolvers.
Evidence: TODO(Toni).

## 2. Kerberos failure from time skew

**Symptom:** logon or share access intermittently fails.

**Cause:** DC and client clocks differ beyond the domain's tolerance.

**Commands used:**

```powershell
w32tm /query /status
w32tm /query /source
w32tm /stripchart /computer:DC01.lab.local /samples:5 /dataonly
Get-WinEvent -FilterHashtable @{ LogName='System'; ProviderName='Microsoft-Windows-Time-Service' } -MaxEvents 10
```

Inspect source and measured offset; time service warnings may appear.

**Fix:** correct the authoritative DC clock using a trusted time source;
the isolated lab may require console adjustment. Restore client domain
hierarchy sync from an elevated prompt:

```powershell
w32tm /config /syncfromflags:domhier /update
w32tm /resync /rediscover
```

Confirm time and retry authentication; never change time to evade policy.

**Lesson:** Kerberos uses time-sensitive tickets.
Evidence: TODO(Toni).

## 3. Account locked out

**Symptom:** a disposable user's password is rejected.

**Cause:** repeated failed authentication crosses lockout threshold.

**Commands used (DC01):**

```powershell
Get-ADDefaultDomainPasswordPolicy
Search-ADAccount -LockedOut -UsersOnly
Get-WinEvent -FilterHashtable @{ LogName='Security'; Id=4740 } -MaxEvents 10
```

Look for the affected user, caller computer, and related failure events.

**Fix:** stop stale credential retries first, then unlock the reviewed
disposable account:

```powershell
Unlock-ADAccount -Identity lab-staff01
```

**Lesson:** unlocking without resolving the source may cause repeat lockout.
Evidence: TODO(Toni).

## 4. GPO does not apply

**Symptom:** Staff control panel restriction or L drive is missing.

**Cause:** user is in the wrong OU, link is disabled, filtering prevents
application, or a new sign-in is needed.

**Commands used:**

```powershell
# DC01:
Get-GPInheritance -Target 'OU=Staff,DC=lab,DC=local'
Get-ADUser -Identity lab-staff01 -Properties DistinguishedName
# Client, as Staff:
gpupdate /force
gpresult /r
Get-WinEvent -LogName 'Microsoft-Windows-GroupPolicy/Operational' -MaxEvents 20
```

Check applied and denied GPO sections and Group Policy processing errors.

**Fix:** restore Staff OU placement and enabled link; check permissions
for authenticated users and relevant security filtering; refresh, then
sign out and back in. Verify L: and the control panel restriction.

**Lesson:** user policy follows user scope and processing context.
Evidence: TODO(Toni).

## 5. Access denied on a share

**Symptom:** Staff cannot write to LabShare or an authorized user cannot read.

**Cause:** effective authorization is the intersection of share and NTFS
permissions; stale group memberships may be present in the logon token.

**Commands used:**

```powershell
# DC01:
Get-SmbShareAccess -Name LabShare
(Get-Acl C:\LabShare).Access
Get-ADGroupMember Staff
Get-ADGroupMember IT-Admins
# Client:
whoami /groups
Test-Path '\\DC01.lab.local\LabShare'
```

Inspect group ACL entries and token membership. Staff read-only is expected;
do not weaken permissions in response to a correct denial.

**Fix:** if access should be granted, restore the intended group membership
or ACL with script 05. Have the user sign out/in and reconnect. Verify read
and write with approved fake users.

**Lesson:** group-based access and least privilege are easier to audit.
Evidence: TODO(Toni).

