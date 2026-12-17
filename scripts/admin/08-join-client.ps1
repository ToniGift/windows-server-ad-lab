#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Joins a disposable Pro/Enterprise Windows client to lab.local.
#>
[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][switch]$IsolatedLab)
$ErrorActionPreference = 'Stop'
if (-not $IsolatedLab -or $env:COMPUTERNAME -eq 'DC01') { throw 'Run only on CLIENT01 in labnet.' }
$computer = Get-CimInstance Win32_ComputerSystem
if ($computer.Manufacturer -notmatch 'innotek|Oracle') { throw 'Expected VirtualBox.' }
if ($computer.PartOfDomain) {
    if ($computer.Domain -ne 'lab.local') { throw 'Unexpected existing domain.' }
    Write-Output 'Already joined to lab.local.'
    return
}
# DC DNS must resolve domain locator records before credentials are requested.
Resolve-DnsName -Name '_ldap._tcp.dc._msdcs.lab.local' -Type SRV -Server '192.168.10.10' | Out-Null
Resolve-DnsName -Name '_ldap._tcp.dc._msdcs.lab.local' -Type SRV | Out-Null
if ($PSCmdlet.ShouldProcess($env:COMPUTERNAME, 'Join lab.local')) {
    $credential = Get-Credential -Message 'Enter authorized LAB domain join credentials'
    Add-Computer -DomainName 'lab.local' -Credential $credential -Restart
}

