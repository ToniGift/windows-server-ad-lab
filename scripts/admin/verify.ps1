#Requires -Version 5.1
<#
.SYNOPSIS
Checks DC or client state; captures no fabricated evidence.
#>
[CmdletBinding()]
param([switch]$Client, [switch]$StaffUser, [ValidatePattern('^[D-Zd-z]:$')][string]$BackupTarget = 'E:')
$ErrorActionPreference = 'Stop'
function Test-LabStep {
    param([string]$Name, [scriptblock]$Check)
    try {
        if (& $Check) { Write-Output "PASS: $Name" } else { Write-Output "FAIL: $Name" }
    } catch { Write-Output "FAIL: $Name - $($_.Exception.Message)" }
}
if ($StaffUser) {
    Test-LabStep '06 Staff applied user GPO' {
        $report = & gpresult.exe /r /scope user 2>&1
        $LASTEXITCODE -eq 0 -and [bool]($report -match 'Lab Staff User Settings')
    }
    Test-LabStep '06 Staff Control Panel restriction' {
        (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' -Name NoControlPanel).NoControlPanel -eq 1
    }
    Test-LabStep '06 Staff L drive' {
        $drive = Get-PSDrive -Name L
        ($drive.DisplayRoot -eq '\\DC01.lab.local\LabShare' -or
            $drive.Root -eq '\\DC01.lab.local\LabShare') -and (Test-Path 'L:\')
    }
    return
}
if ($Client) {
    Test-LabStep '08 domain membership and secure channel' {
        (Get-CimInstance Win32_ComputerSystem).Domain -eq 'lab.local' -and (Test-ComputerSecureChannel)
    }
    Test-LabStep '04 DHCP IPv4' {
        [bool](Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
            $_.PrefixOrigin -eq 'Dhcp' -and $_.IPAddress -match '^192\.168\.10\.(10[0-9]|1[1-4][0-9]|150)$'
        })
    }
    Test-LabStep '06 computer gpresult command' {
        & gpresult.exe /r /scope computer | Out-Null
        $LASTEXITCODE -eq 0
    }
    Write-Output 'TODO(Toni): sign in as Staff and run verify.ps1 -StaffUser without elevation.'
    return
}
Import-Module ActiveDirectory
Import-Module DhcpServer
Import-Module GroupPolicy
Test-LabStep '01 network and name' {
    $ip = Get-NetIPAddress -IPAddress '192.168.10.10' -PrefixLength 24
    $env:COMPUTERNAME -eq 'DC01' -and
        (Get-DnsClientServerAddress -InterfaceIndex $ip.InterfaceIndex -AddressFamily IPv4).ServerAddresses -contains '192.168.10.10'
}
Test-LabStep '02 domain and DNS locator' {
    (Get-ADDomain).DNSRoot -eq 'lab.local' -and
        [bool](Resolve-DnsName '_ldap._tcp.dc._msdcs.lab.local' -Type SRV)
}
Test-LabStep '02 dcdiag exit and failed-test markers' {
    $diagnostic = & dcdiag.exe /q 2>&1
    $LASTEXITCODE -eq 0 -and -not $diagnostic
}
Test-LabStep '03 OUs, groups, sample accounts and membership' {
    $base = (Get-ADDomain).DistinguishedName
    foreach ($ou in @('Staff', 'IT', 'Servers')) {
        if (-not (Get-ADOrganizationalUnit -Identity "OU=$ou,$base")) { return $false }
    }
    foreach ($row in (Import-Csv (Join-Path $PSScriptRoot 'users.sample.csv'))) {
        $user = Get-ADUser -Identity $row.SamAccountName
        if (-not (Get-ADGroupMember -Identity $row.Group | Where-Object DistinguishedName -eq $user.DistinguishedName)) {
            return $false
        }
    }
    $true
}
Test-LabStep '04 active scope and DNS option' {
    $scope = Get-DhcpServerv4Scope -ScopeId '192.168.10.0'
    $dns = Get-DhcpServerv4OptionValue -ScopeId '192.168.10.0' -OptionId 6
    $scope.State -eq 'Active' -and "$($scope.StartRange)" -eq '192.168.10.100' -and
        "$($scope.EndRange)" -eq '192.168.10.150' -and $dns.Value -contains '192.168.10.10'
}
Test-LabStep '05 share and NTFS groups' {
    $share = Get-SmbShare -Name LabShare
    $shareAcl = Get-SmbShareAccess -Name LabShare
    $fileAcl = Get-Acl -LiteralPath $share.Path
    [bool]($shareAcl | Where-Object { $_.AccountName -eq 'LAB\Staff' -and $_.AccessRight -eq 'Read' }) -and
        [bool]($shareAcl | Where-Object { $_.AccountName -eq 'LAB\IT-Admins' -and $_.AccessRight -eq 'Change' }) -and
        [bool]($fileAcl.Access | Where-Object { $_.IdentityReference.Value -eq 'LAB\Staff' -and $_.FileSystemRights -band [System.Security.AccessControl.FileSystemRights]::ReadAndExecute }) -and
        [bool]($fileAcl.Access | Where-Object { $_.IdentityReference.Value -eq 'LAB\IT-Admins' -and $_.FileSystemRights -band [System.Security.AccessControl.FileSystemRights]::Modify })
}
Test-LabStep '06 domain password policy and Staff GPO' {
    $policy = Get-ADDefaultDomainPasswordPolicy
    $gpo = Get-GPO -Name 'Lab Staff User Settings'
    $target = "OU=Staff,$((Get-ADDomain).DistinguishedName)"
    $links = (Get-GPInheritance -Target $target).GpoLinks
    $policy.MinPasswordLength -ge 14 -and $policy.ComplexityEnabled -and
        $policy.LockoutThreshold -eq 5 -and [bool]($links | Where-Object GpoId -eq $gpo.Id) -and
        (Get-GPRegistryValue -Guid $gpo.Id -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' -ValueName NoControlPanel).Value -eq 1 -and
        [bool](Get-GPRegistryValue -Guid $gpo.Id -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run' -ValueName LabMapDrive)
}
$backupArgument = "-backupTarget:$BackupTarget"
Test-LabStep '07 system state backup catalog' {
    $versions = & wbadmin.exe get versions $backupArgument 2>&1
    $LASTEXITCODE -eq 0 -and [bool]($versions -match 'System State')
}
Write-Output 'TODO(Toni): inspect full dcdiag and backup version; run verify.ps1 -Client elevated and -StaffUser as Staff on client.'
