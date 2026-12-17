#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Configures the isolated server adapter and DC hostname.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$InterfaceAlias,
    [Parameter(Mandatory)][switch]$IsolatedLab
)
$ErrorActionPreference = 'Stop'
if (-not $IsolatedLab) { throw 'Confirm VirtualBox labnet isolation.' }
if ((Get-CimInstance Win32_ComputerSystem).Manufacturer -notmatch 'innotek|Oracle') {
    throw 'Expected a VirtualBox guest.'
}
$adapter = Get-NetAdapter -Name $InterfaceAlias
if ($adapter.Status -ne 'Up') { throw 'Connect the labnet adapter first.' }

# A DC must keep a stable address and resolve records using its own DNS.
if ($PSCmdlet.ShouldProcess($InterfaceAlias, 'Set lab IPv4 and rename server')) {
    Set-NetIPInterface -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -Dhcp Disabled
    $existing = @(Get-NetIPAddress -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4)
    if (-not ($existing | Where-Object { $_.IPAddress -eq '192.168.10.10' -and $_.PrefixLength -eq 24 })) {
        # Refuse to overwrite any existing manually configured address.
        if ($existing | Where-Object { $_.PrefixOrigin -eq 'Manual' -and $_.IPAddress -notlike '169.254.*' }) {
            throw 'Unexpected static IPv4. Review the adapter manually.'
        }
        New-NetIPAddress -InterfaceIndex $adapter.ifIndex -IPAddress '192.168.10.10' -PrefixLength 24
    }
    Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses '192.168.10.10'
    if ($env:COMPUTERNAME -ne 'DC01') {
        Rename-Computer -NewName 'DC01'
        Write-Output 'Reboot now, then continue with 02.'
    }
}

