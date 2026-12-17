#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Installs a single DC and creates the lab.local forest.
#>
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run 01 and reboot first.' }
if (-not (Get-NetIPAddress -IPAddress '192.168.10.10' -ErrorAction SilentlyContinue)) {
    throw 'Missing lab IP.'
}
# Domain controllers must not be promoted a second time.
$computer = Get-CimInstance Win32_ComputerSystem
if ($computer.DomainRole -ge 4) {
    if ($computer.Domain -ne 'lab.local') { throw 'Unexpected DC domain.' }
    Write-Output 'Already a lab domain controller.'
    return
}
if ($computer.PartOfDomain) { throw 'Expected a standalone server.' }
if ($PSCmdlet.ShouldProcess('DC01', 'Install AD DS and create lab.local forest')) {
    Install-WindowsFeature AD-Domain-Services -IncludeManagementTools | Out-Null
    Import-Module ADDSDeployment
    # DSRM password is requested securely and never persisted by this script.
    $recovery = Read-Host 'Enter a unique directory recovery password' -AsSecureString
    try {
        Install-ADDSForest -DomainName 'lab.local' -DomainNetbiosName 'LAB' -InstallDns `
            -SafeModeAdministratorPassword $recovery -NoRebootOnCompletion:$false -Force
    } finally {
        $recovery.Dispose()
    }
}

