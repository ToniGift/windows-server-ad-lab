#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Runs Windows Server Backup system state to a separate volume.
#>
[CmdletBinding(SupportsShouldProcess)]
param([ValidatePattern('^[D-Zd-z]:$')][string]$BackupTarget = 'E:')
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run only on DC01 in labnet.' }
Import-Module ActiveDirectory
if ((Get-ADDomain).DNSRoot -ne 'lab.local') { throw 'Wrong domain.' }
if ($BackupTarget -eq $env:SystemDrive -or -not (Test-Path "$BackupTarget\")) {
    throw 'Attach and format a separate backup volume first.'
}
if ($PSCmdlet.ShouldProcess($BackupTarget, 'Create new system state backup')) {
    Install-WindowsFeature Windows-Server-Backup | Out-Null
    # Each invocation requests a fresh backup; older versions are managed by WSB.
    & wbadmin.exe start systemstatebackup "-backupTarget:$BackupTarget" -quiet
    if ($LASTEXITCODE -ne 0) { throw "wbadmin failed: $LASTEXITCODE" }
    & wbadmin.exe get versions "-backupTarget:$BackupTarget"
    if ($LASTEXITCODE -ne 0) { throw 'Unable to list backup versions.' }
}

