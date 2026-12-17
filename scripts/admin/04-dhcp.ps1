#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Configures and authorizes DHCP with no internet gateway.
#>
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run only on DC01 in labnet.' }
Import-Module ActiveDirectory
if ((Get-ADDomain).DNSRoot -ne 'lab.local') { throw 'Wrong domain.' }
if (-not $PSCmdlet.ShouldProcess('DC01', 'Install and configure DHCP')) { return }
Install-WindowsFeature DHCP -IncludeManagementTools | Out-Null
Import-Module DhcpServer
# Authorization prevents rogue domain DHCP services from serving clients.
if (-not (Get-DhcpServerInDC | Where-Object IPAddress -eq '192.168.10.10')) {
    Add-DhcpServerInDC -DnsName 'DC01.lab.local' -IPAddress '192.168.10.10'
}
$scope = Get-DhcpServerv4Scope -ScopeId '192.168.10.0' -ErrorAction SilentlyContinue
if (-not $scope) {
    Add-DhcpServerv4Scope -Name 'labnet clients' -StartRange '192.168.10.100' `
        -EndRange '192.168.10.150' -SubnetMask '255.255.255.0' -State Active
} else {
    Set-DhcpServerv4Scope -ScopeId '192.168.10.0' -StartRange '192.168.10.100' `
        -EndRange '192.168.10.150' -State Active
}
# No router option: all services reside on the internal network.
Set-DhcpServerv4OptionValue -ScopeId '192.168.10.0' -DnsServer '192.168.10.10' -DnsDomain 'lab.local'

