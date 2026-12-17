#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Hardens this disposable DC and reports unapproved privileged membership.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][switch]$IsolatedLab,
    [switch]$EnforceMembership
)
$ErrorActionPreference = 'Stop'
if (-not $IsolatedLab -or $env:COMPUTERNAME -ne 'DC01') { throw 'Isolated DC01 only.' }
Import-Module ActiveDirectory
$domain = Get-ADDomain
if ($domain.DNSRoot -ne 'lab.local') { throw 'Wrong domain.' }
# The built-in Administrator (RID 500) is retained as a recovery account.
$allowedSid = "$($domain.DomainSID.Value)-500"
$adminGroup = Get-ADGroup -Identity "$($domain.DomainSID.Value)-512"
$allowed = Get-ADUser -Identity $allowedSid
if (-not $allowed.Enabled) { throw 'Recovery administrator is disabled. Review before hardening.' }
$members = @(Get-ADGroupMember -Identity $adminGroup)
if (-not ($members | Where-Object { $_.SID.Value -eq $allowedSid })) {
    throw 'Recovery administrator is not a direct Domain Admins member; review manually.'
}
$unexpected = @($members | Where-Object { $_.SID.Value -ne $allowedSid })
if ($unexpected) {
    $unexpected | Select-Object Name, SID, ObjectClass
    if (-not $EnforceMembership) {
        Write-Warning 'Unexpected direct members; review and rerun with -EnforceMembership to remove them.'
    } elseif ($PSCmdlet.ShouldProcess($adminGroup.Name, 'Remove non-allowlisted direct members')) {
        foreach ($member in $unexpected) {
            Remove-ADGroupMember -Identity $adminGroup -Members $member -Confirm:$false
        }
    }
}
if ($PSCmdlet.ShouldProcess('DC01', 'Disable SMBv1, reject LM/NTLMv1, enforce account policy')) {
    # Remove legacy SMB protocol support, retaining modern SMB2/3.
    Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
    $feature = Get-WindowsOptionalFeature -Online -FeatureName SMB1Protocol
    if ($feature.State -ne 'Disabled') {
        Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart | Out-Null
    }
    # LAN Manager authentication level 5 sends NTLMv2 only and refuses LM/NTLMv1.
    New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' `
        -Name LmCompatibilityLevel -PropertyType DWord -Value 5 -Force | Out-Null
    Set-ADDefaultDomainPasswordPolicy -Identity 'lab.local' -MinPasswordLength 14 `
        -ComplexityEnabled $true -PasswordHistoryCount 24 -MinPasswordAge (New-TimeSpan -Days 1) `
        -MaxPasswordAge (New-TimeSpan -Days 90) -ReversibleEncryptionEnabled $false `
        -LockoutThreshold 5 -LockoutDuration (New-TimeSpan -Minutes 15) `
        -LockoutObservationWindow (New-TimeSpan -Minutes 15)
}
Get-SmbServerConfiguration | Select-Object EnableSMB1Protocol, EnableSMB2Protocol
Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name LmCompatibilityLevel
Get-ADDefaultDomainPasswordPolicy
Get-ADGroupMember -Identity $adminGroup
Write-Output 'Reboot if required; verify after Group Policy refresh. TODO(Toni): capture real results.'

