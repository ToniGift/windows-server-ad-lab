#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Creates lab OUs, global security groups, and fake users from a CSV.
#>
[CmdletBinding(SupportsShouldProcess)]
param([string]$CsvPath = (Join-Path $PSScriptRoot 'users.sample.csv'))
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run only on DC01 in labnet.' }
Import-Module ActiveDirectory
if ((Get-ADDomain).DNSRoot -ne 'lab.local') { throw 'Wrong domain.' }
$base = (Get-ADDomain).DistinguishedName
$rows = @(Import-Csv -LiteralPath $CsvPath)
foreach ($row in $rows) {
    if ($row.SamAccountName -notmatch '^lab-[a-z0-9-]{1,16}$' -or
        $row.OU -notin @('Staff', 'IT') -or $row.Group -notin @('Staff', 'IT-Admins')) {
        throw 'CSV must contain lab-only usernames and approved OUs/groups.'
    }
}
if (-not $PSCmdlet.ShouldProcess('lab.local', 'Create organizational units, groups and users')) { return }
# Separate user management and server policy targeting.
foreach ($ou in @('Staff', 'IT', 'Servers')) {
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$ou'" -SearchBase $base -SearchScope OneLevel)) {
        New-ADOrganizationalUnit -Name $ou -Path $base -ProtectedFromAccidentalDeletion $true
    }
}
foreach ($group in @('IT-Admins', 'Staff')) {
    $ou = if ($group -eq 'IT-Admins') { 'IT' } else { 'Staff' }
    if (-not (Get-ADGroup -Filter "SamAccountName -eq '$group'")) {
        New-ADGroup -Name $group -SamAccountName $group -GroupScope Global -GroupCategory Security -Path "OU=$ou,$base"
    }
}
foreach ($row in $rows) {
    $sam = $row.SamAccountName
    $user = Get-ADUser -Filter "SamAccountName -eq '$sam'"
    if (-not $user) {
        $secure = Read-Host "Unique temporary password for $sam" -AsSecureString
        try {
            New-ADUser -Name $row.DisplayName -DisplayName $row.DisplayName -SamAccountName $sam `
                -UserPrincipalName "$sam@lab.local" -Path "OU=$($row.OU),$base" `
                -AccountPassword $secure -Enabled $true -ChangePasswordAtLogon $true
        } finally { $secure.Dispose() }
        $user = Get-ADUser -Identity $sam
    }
    # Grant roles through groups, never individually.
    if (-not (Get-ADGroupMember -Identity $row.Group | Where-Object DistinguishedName -eq $user.DistinguishedName)) {
        Add-ADGroupMember -Identity $row.Group -Members $user
    }
}

