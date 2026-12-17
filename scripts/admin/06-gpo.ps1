#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Sets domain password policy and Staff-only user policies.
#>
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run only on DC01 in labnet.' }
Import-Module ActiveDirectory
if ((Get-ADDomain).DNSRoot -ne 'lab.local') { throw 'Wrong domain.' }
Import-Module GroupPolicy
$base = (Get-ADDomain).DistinguishedName
if (-not $PSCmdlet.ShouldProcess('lab.local', 'Set password and Staff GPO policy')) { return }
# Account policy belongs at domain scope, not an individual user OU.
Set-ADDefaultDomainPasswordPolicy -Identity 'lab.local' -MinPasswordLength 14 `
    -ComplexityEnabled $true -PasswordHistoryCount 24 -MinPasswordAge (New-TimeSpan -Days 1) `
    -MaxPasswordAge (New-TimeSpan -Days 90) -ReversibleEncryptionEnabled $false `
    -LockoutThreshold 5 -LockoutDuration (New-TimeSpan -Minutes 15) `
    -LockoutObservationWindow (New-TimeSpan -Minutes 15)
# Use the supported policy registry API; Run maps the drive at next sign-in.
# Reserve L: for this lab, and do not overwrite another mapped drive.
$gpoName = 'Lab Staff User Settings'
$target = "OU=Staff,$base"
$gpo = Get-GPO -Name $gpoName -ErrorAction SilentlyContinue
if (-not $gpo) { $gpo = New-GPO -Name $gpoName }
if (-not ((Get-GPInheritance -Target $target).GpoLinks | Where-Object GpoId -eq $gpo.Id)) {
    New-GPLink -Guid $gpo.Id -Target $target | Out-Null
}
Set-GPRegistryValue -Guid $gpo.Id -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' `
    -ValueName 'NoControlPanel' -Type DWord -Value 1 | Out-Null
Set-GPRegistryValue -Guid $gpo.Id -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run' `
    -ValueName 'LabMapDrive' -Type String -Value 'net.exe use L: \\DC01.lab.local\LabShare /persistent:no' | Out-Null
Write-Output 'Review Default Domain Policy account-policy settings in GPMC; see docs/admin-policy.md.'

