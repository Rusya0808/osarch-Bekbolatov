#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

# Paths built strictly from $PSScriptRoot so the script works from any directory
$labRoot       = Split-Path -Parent $PSScriptRoot
$inputDir      = Join-Path $labRoot 'input'
$outputDir     = Join-Path $labRoot 'output'
$staffPath     = Join-Path $inputDir 'staff.csv'
$inventoryPath = Join-Path $inputDir 'inventory.csv'
$cleanCsvPath  = Join-Path $outputDir 'fleet-clean.csv'
$reportPath    = Join-Path $outputDir 'fleet-report.html'

if (-not (Test-Path $outputDir)) {
    New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
}

# --- Step 1: Collect live data from the current machine ---
if ($IsWindows) {
    $osInfo     = Get-CimInstance -ClassName Win32_OperatingSystem
    $csInfo     = Get-CimInstance -ClassName Win32_ComputerSystem
    $diskInfo   = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
    $hostName   = $env:COMPUTERNAME
    $osVersion  = "$($osInfo.Caption.Trim()) $($osInfo.Version.Trim())"
    $memoryGB   = [math]::Round($csInfo.TotalPhysicalMemory / 1GB, 1)
    $freeDiskGB = [math]::Round($diskInfo.FreeSpace / 1GB, 1)
    $uptimeDays = [math]::Round((Get-Uptime).TotalDays, 1)
    $lastUser   = if ($csInfo.UserName) { $csInfo.UserName } else { $env:USERNAME }
} else {
    $hostName   = [Environment]::MachineName
    $osVersion  = [Environment]::OSVersion.VersionString
    $memBytes   = if ($IsMacOS) { [double](sysctl -n hw.memsize) } else { [double]((free -b | Select-String '^Mem:').ToString().Split(' ', [System.StringSplitOptions]::RemoveEmptyEntries)[1]) }
    $memoryGB   = [math]::Round($memBytes / 1GB, 1)
    $rootDrive  = Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -eq '/' } | Select-Object -First 1
    $freeDiskGB = [math]::Round($rootDrive.Free / 1GB, 1)
    $uptimeDays = [math]::Round((Get-Uptime).TotalDays, 1)
    $lastUser   = [Environment]::UserName
}

$liveMachine = [PSCustomObject]@{
    Hostname   = $hostName
    OS         = $osVersion
    MemoryGB   = $memoryGB
    FreeDiskGB = $freeDiskGB
    UptimeDays = $uptimeDays
    LastUser   = $lastUser
    ReportedAt = (Get-Date).ToString('yyyy-MM-dd HH:mm')
}

# --- Load inventory and add live machine ---
$inventoryRaw = Import-Csv -Path $inventoryPath
$allMachines  = @($inventoryRaw) + @($liveMachine)

$machineByHost = @{}
foreach ($m in $allMachines) {
    $key = $m.Hostname.Trim().ToUpperInvariant()
    if ($key) {
        $machineByHost[$key] = $m
    }
}

# --- Step 3: Clean staff list, repair what can be repaired, flag what cannot ---
$deptLookup = @{
    'it'                     = 'IT'
    'i.t.'                   = 'IT'
    'information technology' = 'IT'
    'finance'                = 'Finance'
    'fin'                    = 'Finance'
    'hr'                     = 'HR'
    'human resources'        = 'HR'
    'sales'                  = 'Sales'
    'logistics'              = 'Logistics'
}

$staffRaw          = @(Import-Csv -Path $staffPath)
$rowsIn            = $staffRaw.Count
$duplicatesRemoved = 0
$seenIds           = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$cleanRows         = [System.Collections.Generic.List[object]]::new()
$assignedHosts     = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$culture           = [System.Globalization.CultureInfo]::InvariantCulture
$dateStyles        = [System.Globalization.DateTimeStyles]::None

foreach ($row in $staffRaw) {
    $empId    = "$($row.EmployeeId)".Trim()
    $fullName = "$($row.FullName)".Trim()
    $rawDept  = "$($row.Department)".Trim()
    $email    = "$($row.Email)".Trim().ToLowerInvariant()
    $hostVal  = "$($row.Hostname)".Trim()
    $rawDate  = "$($row.HireDate)".Trim()

    # Deduplicate after normalising EmployeeId (keep the first, count the rest)
    if ($empId -ne '') {
        if (-not $seenIds.Add($empId)) {
            $duplicatesRemoved++
            continue
        }
    }

    $issues = [System.Collections.Generic.List[string]]::new()

    if ($empId -eq '')    { $issues.Add('missing EmployeeId') }
    if ($fullName -eq '') { $issues.Add('missing FullName') }

    # Department mapping
    $dept = ''
    if ($rawDept -eq '') {
        $issues.Add('missing Department')
    } elseif ($deptLookup.ContainsKey($rawDept.ToLowerInvariant())) {
        $dept = $deptLookup[$rawDept.ToLowerInvariant()]
    } else {
        $dept = $rawDept
        $issues.Add("unknown Department '$rawDept'")
    }

    # HireDate parsing (strictly yyyy-MM-dd or dd.MM.yyyy)
    $hireDate = ''
    if ($rawDate -eq '') {
        $issues.Add('missing HireDate')
    } else {
        $parsedDate = [datetime]::MinValue
        if ([datetime]::TryParseExact($rawDate, 'yyyy-MM-dd', $culture, $dateStyles, [ref]$parsedDate) -or
            [datetime]::TryParseExact($rawDate, 'dd.MM.yyyy', $culture, $dateStyles, [ref]$parsedDate)) {
            $hireDate = $parsedDate.ToString('yyyy-MM-dd')
        } else {
            $hireDate = $rawDate
            $issues.Add("invalid HireDate '$rawDate'")
        }
    }

    # --- Step 4: Join to machine on Hostname ---
    $os = ''; $mem = ''; $freeDisk = ''; $uptime = ''
    if ($hostVal -eq '') {
        $issues.Add('missing Hostname')
    } else {
        $hostKey = $hostVal.ToUpperInvariant()
        [void]$assignedHosts.Add($hostKey)
        if ($machineByHost.ContainsKey($hostKey)) {
            $m        = $machineByHost[$hostKey]
            $os       = $m.OS
            $mem      = [double]::Parse("$($m.MemoryGB)", $culture)
            $freeDisk = [double]::Parse("$($m.FreeDiskGB)", $culture)
            $uptime   = [double]::Parse("$($m.UptimeDays)", $culture)
        } else {
            $issues.Add('no machine report')
        }
    }

    $status = if ($issues.Count -gt 0) { 'FLAGGED' } else { 'OK' }
    $issueText = $issues -join '; '

    $cleanRows.Add([PSCustomObject]@{
        EmployeeId = $empId
        FullName   = $fullName
        Department = $dept
        Email      = $email
        Hostname   = $hostVal
        HireDate   = $hireDate
        OS         = $os
        MemoryGB   = $mem
        FreeDiskGB = $freeDisk
        UptimeDays = $uptime
        Status     = $status
        Issue      = $issueText
    })
}

# Counts
$flaggedRows = @($cleanRows | Where-Object { $_.Status -eq 'FLAGGED' })
$okRows      = @($cleanRows | Where-Object { $_.Status -eq 'OK' })

# Machines with no owner
$orphanMachines = @($allMachines | Where-Object {
    $k = $_.Hostname.Trim().ToUpperInvariant()
    $k -and (-not $assignedHosts.Contains($k))
} | Sort-Object Hostname)

# Needs attention: FreeDiskGB < 10 or UptimeDays > 30
$ownerByHost = @{}
foreach ($p in $cleanRows) {
    if ($p.Hostname) { $ownerByHost[$p.Hostname.ToUpperInvariant()] = $p.FullName }
}

$needsAttention = @(foreach ($m in $allMachines) {
    $fd = [double]::Parse("$($m.FreeDiskGB)", $culture)
    $up = [double]::Parse("$($m.UptimeDays)", $culture)
    if ($fd -lt 10 -or $up -gt 30) {
        $reasons = @()
        if ($fd -lt 10) { $reasons += "Low disk ($fd GB)" }
        if ($up -gt 30) { $reasons += "High uptime ($up days)" }
        $k = $m.Hostname.Trim().ToUpperInvariant()
        [PSCustomObject]@{
            Hostname   = $m.Hostname
            Owner      = if ($ownerByHost.ContainsKey($k)) { $ownerByHost[$k] } else { '(No owner)' }
            OS         = $m.OS
            FreeDiskGB = $fd
            UptimeDays = $up
            Reason     = $reasons -join '; '
        }
    }
}) | Sort-Object Hostname

# --- Step 5: Export CSV and HTML ---
$cleanRows | Export-Csv -Path $cleanCsvPath -NoTypeInformation -Encoding utf8BOM

$css = @"
<style>
  body { font-family: Segoe UI, Arial, sans-serif; margin: 28px; color: #222; background: #fafafa; }
  h1 { border-bottom: 2px solid #2b579a; padding-bottom: 6px; }
  h2 { margin-top: 28px; color: #2b579a; }
  h3 { margin-top: 20px; color: #333; }
  table { border-collapse: collapse; width: 100%; margin: 10px 0 20px 0; background: #fff; font-size: 14px; }
  th, td { border: 1px solid #d0d7de; padding: 6px 10px; text-align: left; }
  th { background: #eef3f9; }
  tr:nth-child(even) { background: #f8fafc; }
  .summary-box { background: #fff; border: 1px solid #d0d7de; padding: 12px 16px; display: inline-block; border-radius: 6px; }
</style>
"@

$summaryObj = [PSCustomObject]@{
    RowsIn            = $rowsIn
    DuplicatesRemoved = $duplicatesRemoved
    RowsFlagged       = $flaggedRows.Count
    RowsOK            = $okRows.Count
    Check             = "$rowsIn = $($okRows.Count) + $($flaggedRows.Count) + $duplicatesRemoved"
}

$fragments = [System.Collections.Generic.List[string]]::new()
$fragments.Add("<h1>Fleet Report</h1><p>Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm') on host <strong>$hostName</strong></p>")
$fragments.Add("<h2>Summary</h2>")
$fragments.Add(($summaryObj | ConvertTo-Html -Fragment) -join "`n")

$fragments.Add("<h2>Staff by Department</h2>")
$deptGroups = $cleanRows | Group-Object { if ($_.Department) { $_.Department } else { '(No Department)' } } | Sort-Object Name
foreach ($g in $deptGroups) {
    $fragments.Add("<h3>$($g.Name) ($($g.Count))</h3>")
    $sortedGroup = $g.Group | Sort-Object FullName | Select-Object EmployeeId, FullName, Email, Hostname, HireDate, OS, MemoryGB, FreeDiskGB, UptimeDays, Status, Issue
    $fragments.Add(($sortedGroup | ConvertTo-Html -Fragment) -join "`n")
}

$fragments.Add("<h2>Needs Attention (FreeDiskGB &lt; 10 or UptimeDays &gt; 30) — $($needsAttention.Count)</h2>")
$fragments.Add(($needsAttention | ConvertTo-Html -Fragment) -join "`n")

$fragments.Add("<h2>Machines With No Owner — $($orphanMachines.Count)</h2>")
$fragments.Add(($orphanMachines | Select-Object Hostname, OS, MemoryGB, FreeDiskGB, UptimeDays, LastUser | ConvertTo-Html -Fragment) -join "`n")

$fragments.Add("<h2>Flagged Rows — $($flaggedRows.Count)</h2>")
$fragments.Add(($flaggedRows | Select-Object EmployeeId, FullName, Department, Hostname, HireDate, Status, Issue | ConvertTo-Html -Fragment) -join "`n")

$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Fleet Report</title>
$css
</head>
<body>
$($fragments -join "`n")
</body>
</html>
"@

Set-Content -Path $reportPath -Value $html -Encoding utf8BOM

Write-Host "Fleet report generated successfully:"
Write-Host "  CSV : $cleanCsvPath"
Write-Host "  HTML: $reportPath"
Write-Host "  Rows: in=$rowsIn | OK=$($okRows.Count) | flagged=$($flaggedRows.Count) | duplicates=$duplicatesRemoved"
