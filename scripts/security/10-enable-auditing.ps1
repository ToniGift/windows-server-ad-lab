#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Enables the advanced audit subcategories needed by the lab detections.
#>
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run only on DC01 in labnet.' }
Import-Module ActiveDirectory
if ((Get-ADDomain).DNSRoot -ne 'lab.local') { throw 'Wrong domain.' }
if (-not $PSCmdlet.ShouldProcess('DC01', 'Enable advanced audit policy')) { return }
# Force subcategory policy to take precedence over legacy category policy.
New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' `
    -Name SCENoApplyLegacyAuditPolicy -PropertyType DWord -Value 1 -Force | Out-Null
# English Server 2022 auditpol subcategory names.
foreach ($category in @(
    'Logon',
    'Account Lockout',
    'User Account Management',
    'Security Group Management',
    'Kerberos Service Ticket Operations',
    'Kerberos Authentication Service',
    'Credential Validation',
    'Other Logon/Logoff Events',
    'Audit Policy Change'
)) {
    & auditpol.exe /set "/subcategory:$category" /success:enable /failure:enable
    if ($LASTEXITCODE -ne 0) { throw "auditpol failed for $category" }
}
& auditpol.exe /get /category:*
if ($LASTEXITCODE -ne 0) { throw 'Could not verify audit policy.' }
# TODO(Toni): capture actual effective audit settings after gpupdate.

