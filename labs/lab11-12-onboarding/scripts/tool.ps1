<#
.SYNOPSIS
  Small admin tool for system checks and onboarding a new employee.
.DESCRIPTION
  Supports Disk, Users, Check, and NewUser actions with strict input validation
  and idempotent account creation (no Administrator privileges granted).
.EXAMPLE
  .\tool.ps1 -Action Disk
  Shows filesystem drive usage.
.EXAMPLE
  .\tool.ps1 -Action Check -UserName dabenova
  Shows account details for dabenova.
.EXAMPLE
  .\tool.ps1 -Action NewUser -UserName dabenova
  Onboards dabenova into Users and staff (run as Administrator).
#>
[CmdletBinding()]
param(
    [string]$Action,
    [string]$UserName
)

# Validate after script binding so invalid input can return the required exit 2.
function Test-ValidAction {
    [CmdletBinding()]
    param(
        [ValidateSet('Disk','Users','Check','NewUser')]
        [string]$Candidate
    )
    return $true
}

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (Test-Path Variable:PSNativeCommandUseErrorActionPreference) {
    $PSNativeCommandUseErrorActionPreference = $false
}

function Fail-BadInput {
    param([string]$Message)
    Write-Host $Message
    exit 2
}

function Test-ValidUserName {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) {
        Fail-BadInput "tool.ps1: give a user name, for example: tool.ps1 -Action Check -UserName dabenova"
    }
    if ($Name -cnotmatch '^[a-z][a-z0-9]{2,15}$') {
        Fail-BadInput "tool.ps1: user name must be 3-16 lowercase letters or digits, got '$Name'"
    }
}

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Ensure-LocalAccountsModule {
    if (-not (Get-Command -Name Get-LocalUser -ErrorAction SilentlyContinue)) {
        try {
            Import-Module Microsoft.PowerShell.LocalAccounts -ErrorAction Stop
        }
        catch {
            if ($PSVersionTable.PSEdition -eq 'Core') {
                Import-Module Microsoft.PowerShell.LocalAccounts -UseWindowsPowerShell -ErrorAction Stop
            }
            else { throw }
        }
    }
}

function Invoke-DiskAction { Get-PSDrive -PSProvider FileSystem }
function Invoke-UsersAction {
    quser.exe | Out-Host
    exit $LASTEXITCODE
}
function Invoke-CheckAction {
    param([string]$Name)
    Test-ValidUserName -Name $Name
    $ErrorActionPreference = 'Continue'
    net.exe user $Name 2>&1 | ForEach-Object { $_.ToString() } | Out-Host
    exit $LASTEXITCODE
}

function Invoke-NewUserAction {
    param([string]$Name)
    Test-ValidUserName -Name $Name

    if (-not (Test-IsAdministrator)) {
        Fail-BadInput "tool.ps1: NewUser requires Administrator rights; run PowerShell as Administrator."
    }

    Ensure-LocalAccountsModule

    if (Get-LocalUser -Name $Name -ErrorAction SilentlyContinue) {
        Write-Host "tool.ps1: account '$Name' already exists - nothing changed."
        exit 3
    }

    if (-not (Get-LocalGroup -Name 'staff' -ErrorAction SilentlyContinue)) {
        New-LocalGroup -Name 'staff' | Out-Null
    }

    $pw = Read-Host -AsSecureString "Password"
    $account = New-LocalUser -Name $Name -Password $pw
    $memberSid = $account.SID.Value

    $usersGroup = (Get-LocalGroup -SID 'S-1-5-32-545').Name
    foreach ($group in @($usersGroup, 'staff')) {
        $existing = Get-LocalGroupMember -Group $group |
            Where-Object { $_.SID.Value -eq $memberSid }
        if (-not $existing) {
            Add-LocalGroupMember -Group $group -Member $memberSid
        }
    }

    net.exe user $Name /passwordreq:yes | Out-Null
    if ($LASTEXITCODE -ne 0) {
        [Console]::Error.WriteLine("tool.ps1: failed to require a password for '$Name'")
        exit 1
    }
    net.exe user $Name /logonpasswordchg:yes | Out-Null
    if ($LASTEXITCODE -ne 0) {
        [Console]::Error.WriteLine("tool.ps1: failed to enforce password change at next logon for '$Name'")
        exit 1
    }

    Write-Host "tool.ps1: onboarded '$Name' (groups: $usersGroup, staff; password change required at next logon)"
}

if (-not $PSBoundParameters.ContainsKey('Action')) {
    Write-Output "1) Disk"
    Write-Output "2) Users"
    Write-Output "3) Check"
    Write-Output "4) NewUser"
    $choice = Read-Host "Choose entry [1-4 or name]"
    switch ($choice) {
        '1'       { $Action = 'Disk' }
        'Disk'    { $Action = 'Disk' }
        '2'       { $Action = 'Users' }
        'Users'   { $Action = 'Users' }
        '3'       { $Action = 'Check' }
        'Check'   { $Action = 'Check' }
        '4'       { $Action = 'NewUser' }
        'NewUser' { $Action = 'NewUser' }
        default   { Fail-BadInput "tool.ps1: '$choice' is not an entry. Use Disk, Users, Check or NewUser." }
    }
    if (($Action -eq 'Check' -or $Action -eq 'NewUser') -and [string]::IsNullOrWhiteSpace($UserName)) {
        $UserName = Read-Host "UserName"
    }
}

try {
    [void](Test-ValidAction -Candidate $Action -ErrorAction Stop)
}
catch {
    Fail-BadInput "tool.ps1: '$Action' is not an entry. Use Disk, Users, Check or NewUser."
}

try {
    switch ($Action) {
        'Disk'    { Invoke-DiskAction }
        'Users'   { Invoke-UsersAction }
        'Check'   { Invoke-CheckAction -Name $UserName }
        'NewUser' { Invoke-NewUserAction -Name $UserName }
        default   { Fail-BadInput "tool.ps1: '$Action' is not an entry. Use Disk, Users, Check or NewUser." }
    }
}
catch {
    [Console]::Error.WriteLine("tool.ps1: $($_.Exception.Message)")
    exit 1
}
exit 0
