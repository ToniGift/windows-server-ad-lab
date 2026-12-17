#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Creates a group-authorized lab file share.
#>
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run only on DC01 in labnet.' }
Import-Module ActiveDirectory
if ((Get-ADDomain).DNSRoot -ne 'lab.local') { throw 'Wrong domain.' }
$path = 'C:\LabShare'
$name = 'LabShare'
$staff = 'LAB\Staff'
$it = 'LAB\IT-Admins'
$admins = ([System.Security.Principal.SecurityIdentifier]'S-1-5-32-544').Translate(
    [System.Security.Principal.NTAccount]).Value
$system = ([System.Security.Principal.SecurityIdentifier]'S-1-5-18').Translate(
    [System.Security.Principal.NTAccount]).Value
$share = Get-SmbShare -Name $name -ErrorAction SilentlyContinue
if ($share -and $share.Path -ne $path) { throw 'Unexpected share path; review manually.' }
if (-not $PSCmdlet.ShouldProcess($path, 'Create share and enforce group ACLs')) { return }
New-Item -ItemType Directory -Path $path -Force | Out-Null
# Both layers must allow access. Staff reads; IT modifies; system/admins recover.
$acl = Get-Acl -LiteralPath $path
$acl.SetAccessRuleProtection($true, $false)
foreach ($rule in @($acl.Access)) { $acl.RemoveAccessRuleSpecific($rule) }
foreach ($entry in @(
    @{ Identity = $staff; Rights = 'ReadAndExecute' },
    @{ Identity = $it; Rights = 'Modify' },
    @{ Identity = $admins; Rights = 'FullControl' },
    @{ Identity = $system; Rights = 'FullControl' }
)) {
    $rule = [System.Security.AccessControl.FileSystemAccessRule]::new(
        $entry.Identity, $entry.Rights, 'ContainerInherit,ObjectInherit', 'None', 'Allow')
    $acl.AddAccessRule($rule)
}
Set-Acl -LiteralPath $path -AclObject $acl
if (-not $share) {
    New-SmbShare -Name $name -Path $path -ReadAccess $staff -ChangeAccess $it -FullAccess $admins | Out-Null
} else {
    foreach ($entry in @(Get-SmbShareAccess -Name $name)) {
        if ($entry.AccessControlType -eq 'Deny') {
            Unblock-SmbShareAccess -Name $name -AccountName $entry.AccountName -Force
        } else {
            Revoke-SmbShareAccess -Name $name -AccountName $entry.AccountName -Force
        }
    }
    Grant-SmbShareAccess -Name $name -AccountName $staff -AccessRight Read -Force
    Grant-SmbShareAccess -Name $name -AccountName $it -AccessRight Change -Force
    Grant-SmbShareAccess -Name $name -AccountName $admins -AccessRight Full -Force
}

