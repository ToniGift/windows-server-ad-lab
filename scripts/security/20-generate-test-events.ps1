#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Generates benign, disposable account management events; prompts for manual logons.
#>
[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][switch]$IsolatedLab)
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run only on DC01 in labnet.' }
Import-Module ActiveDirectory
if ((Get-ADDomain).DNSRoot -ne 'lab.local') { throw 'Wrong domain.' }
Write-Warning 'ISOLATED LAB ONLY: do not run on production, OT or any third-party domain.'
if (-not $IsolatedLab) { throw 'Explicit lab isolation confirmation required.' }
$testSam = 'lab-event-test'
$existing = Get-ADUser -Filter "SamAccountName -eq '$testSam'"
if ($existing) { throw 'Test account exists; inspect and remove it manually before rerun.' }
if (-not $PSCmdlet.ShouldProcess($testSam, 'Create disposable user, add/remove lab group, delete user')) { return }
$secure = Read-Host 'Set a temporary unique test account password' -AsSecureString
$created = $false
try {
    New-ADUser -Name 'Fake Event Test' -SamAccountName $testSam -Path 'OU=Staff,DC=lab,DC=local' `
        -AccountPassword $secure -Enabled $true
    $created = $true
    # IT-Admins is only a lab share-access group, never Domain Admins.
    Add-ADGroupMember -Identity 'IT-Admins' -Members $testSam
    Remove-ADGroupMember -Identity 'IT-Admins' -Members $testSam -Confirm:$false

    # Staff read access lets a correct authentication complete without elevated rights.
    Add-ADGroupMember -Identity 'Staff' -Members $testSam
    # Manual attempts avoid password storage and automation of credential guesses.
    Write-Output 'On CLIENT01, use a fresh local session with no DC SMB connections.'
    Write-Output 'Run: net use \\192.168.10.10\LabShare /user:LAB\lab-event-test *'
    Write-Output 'Enter an intentionally incorrect password three times manually, then the correct one.'
    Write-Output 'Use the IP-based share path so authentication normally uses NTLMv2; verify actual events.'
    Write-Output 'After a successful read, run net use \\192.168.10.10\LabShare /delete on CLIENT01.'
    Write-Output 'Disconnect the test connection on CLIENT01; do not clear existing connections.'
    $null = Read-Host 'Press Enter after manual test attempts and collecting evidence (or to skip)'
} finally {
    $secure.Dispose()
    if ($created) {
        Remove-ADUser -Identity $testSam -Confirm:$false
    }
}
Write-Output 'TODO(Toni): inspect real Security events; no event IDs are guaranteed by script completion.'
