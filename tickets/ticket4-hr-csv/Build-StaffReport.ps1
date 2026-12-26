<#
.SYNOPSIS
Cleans the HR staff export and builds a report by department.
.DESCRIPTION
Removes duplicate records by normalised email, normalises employee names,
department names and hire dates, and retains and flags unrepairable records.
Creates staff-clean.csv and staff-report.html in the specified output directory.
The input CSV must have EmployeeID, FullName, Email, Department, Position,
HireDate and Salary headers. The source file is never modified.
.PARAMETER InputPath
Path to the source CSV.
.PARAMETER OutputDir
Directory for staff-clean.csv and staff-report.html.
.EXAMPLE
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$InputPath,
    [Parameter(Mandatory)][string]$OutputDir
)

$ErrorActionPreference = 'Stop'
$culture = [System.Globalization.CultureInfo]::InvariantCulture
$columns = @('EmployeeID', 'FullName', 'Email', 'Department', 'Position', 'HireDate', 'Salary')
# The export mixes ISO (year-month-day), dotted day-month-year and US slash dates.
$dateFormats = [string[]]@('yyyy-MM-dd', 'd.M.yyyy', 'dd.MM.yyyy', 'M/d/yyyy', 'MM/dd/yyyy')
$departmentAliases = @{
    'it' = 'IT'; 'informationtechnology' = 'IT'; 'informationtech' = 'IT'
    'hr' = 'HR'; 'humanresources' = 'HR'; 'humanresource' = 'HR'
    'fin' = 'Finance'; 'finance' = 'Finance'
    'sales' = 'Sales'; 'ops' = 'Operations'; 'operations' = 'Operations'
}

function Clean-Text {
    param([AllowNull()][string]$Value)
    return (($Value -replace '\s+', ' ').Trim())
}
function Format-Name {
    param([string]$Value)
    return $culture.TextInfo.ToTitleCase($Value.ToLower($culture))
}
function Format-Department {
    param([string]$Value)
    if (-not $Value) { return '' }
    $key = ($Value.ToLowerInvariant() -replace '[\s.\-_]', '')
    if ($departmentAliases.ContainsKey($key)) { return $departmentAliases[$key] }
    # Keep new departments rather than discarding or guessing their identity.
    return (Format-Name $Value)
}
function Escape-Html {
    param([AllowNull()][object]$Value)
    return [System.Net.WebUtility]::HtmlEncode([string]$Value)
}
function Get-GroupName {
    param($Record)
    if ([string]::IsNullOrWhiteSpace($Record.Department)) { return '(Missing department)' }
    return $Record.Department
}
function Format-SalaryTotal {
    param([object[]]$Records)
    [decimal]$total = 0
    foreach ($record in $Records) {
        [decimal]$salary = 0
        if ([decimal]::TryParse([string]$record.Salary, [System.Globalization.NumberStyles]::Number,
                $culture, [ref]$salary) -and $salary -ge 0) {
            $total += $salary
        }
    }
    return $total.ToString('0.############################', $culture)
}

if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
    [Console]::Error.WriteLine("Input file not found: $InputPath")
    exit 1
}

try {
    # Import-Csv handles quoted commas, escaped quotes and Unicode input.
    $source = @(Import-Csv -LiteralPath $InputPath -Encoding UTF8)
    if ($source.Count -eq 0) { throw 'Input CSV contains no staff records.' }
    $headers = @($source[0].PSObject.Properties.Name)
    $missingHeaders = @($columns | Where-Object { $_ -notin $headers })
    if ($missingHeaders.Count -gt 0) {
        throw "Missing required CSV columns: $($missingHeaders -join ', ')"
    }

    # Resolve the output path and guard the raw source against accidental overwrite.
    $outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDir)
    $cleanPath = Join-Path $outputPath 'staff-clean.csv'
    $reportPath = Join-Path $outputPath 'staff-report.html'
    $inputFull = (Resolve-Path -LiteralPath $InputPath).ProviderPath
    if ($inputFull -ieq $cleanPath -or $inputFull -ieq $reportPath) {
        throw 'Output file must not overwrite the input CSV.'
    }

    $records = [System.Collections.Generic.List[object]]::new()
    $rowNumber = 0
    foreach ($row in $source) {
        $rowNumber++
        $issues = [System.Collections.Generic.List[string]]::new()
        $employeeID = Clean-Text $row.EmployeeID
        $name = Format-Name (Clean-Text $row.FullName)
        $email = (Clean-Text $row.Email).ToLowerInvariant()
        $department = Format-Department (Clean-Text $row.Department)
        $position = Clean-Text $row.Position
        $date = Clean-Text $row.HireDate
        $salaryText = Clean-Text $row.Salary

        if (-not $employeeID) { $issues.Add('Missing EmployeeID') }
        if (-not $name) { $issues.Add('Missing FullName') }
        $validEmail = $false
        if (-not $email) {
            $issues.Add('Missing Email')
        } elseif ($email -notmatch '^[^\s@]+@[^\s@]+\.[^\s@]+$') {
            $issues.Add('Invalid Email')
        } else {
            $validEmail = $true
        }
        if (-not $department) { $issues.Add('Missing Department') }
        if (-not $position) { $issues.Add('Missing Position') }

        if (-not $date) {
            $issues.Add('Missing HireDate')
        } else {
            [datetime]$parsed = [datetime]::MinValue
            if ([datetime]::TryParseExact($date, $dateFormats, $culture,
                    [System.Globalization.DateTimeStyles]::None, [ref]$parsed)) {
                $date = $parsed.ToString('yyyy-MM-dd', $culture)
            } else {
                $issues.Add('Invalid HireDate')
            }
        }

        [decimal]$salary = 0
        if (-not $salaryText) {
            $issues.Add('Missing Salary')
        } elseif ([decimal]::TryParse($salaryText, [System.Globalization.NumberStyles]::Number,
                    $culture, [ref]$salary) -and $salary -ge 0) {
            $salaryText = $salary.ToString('0.############################', $culture)
        } else {
            $issues.Add('Invalid Salary')
        }

        # Preserve every original column, including any future extra fields.
        $fields = [ordered]@{}
        foreach ($header in $headers) { $fields[$header] = $row.$header }
        $fields['EmployeeID'] = $employeeID
        $fields['FullName'] = $name
        $fields['Email'] = $email
        $fields['Department'] = $department
        $fields['Position'] = $position
        $fields['HireDate'] = $date
        $fields['Salary'] = $salaryText
        $fields['SourceRow'] = $rowNumber
        $fields['Status'] = if ($issues.Count -gt 0) { 'REVIEW' } else { 'OK' }
        $fields['Issues'] = $issues -join '; '
        $records.Add([pscustomobject]@{
            Data = [pscustomobject]$fields
            IssueCount = $issues.Count
            ValidEmail = $validEmail
        })
    }

    # Keep the most complete version of each valid email (earliest on ties).
    # A missing/malformed email is not a reliable identity: retain it for review.
    $clean = [System.Collections.Generic.List[object]]::new()
    $duplicateAudit = [System.Collections.Generic.List[object]]::new()
    $valid = @($records | Where-Object ValidEmail)
    foreach ($group in ($valid | Group-Object { $_.Data.Email })) {
        $ordered = @($group.Group | Sort-Object IssueCount, @{Expression = { $_.Data.SourceRow }})
        $winner = $ordered[0].Data
        $clean.Add($winner)
        foreach ($discarded in ($ordered | Select-Object -Skip 1)) {
            $conflicts = @($columns | Where-Object {
                $_ -ne 'Email' -and
                -not [string]::IsNullOrWhiteSpace([string]$winner.$_) -and
                -not [string]::IsNullOrWhiteSpace([string]$discarded.Data.$_) -and
                [string]$winner.$_ -cne [string]$discarded.Data.$_
            })
            if ($conflicts.Count -gt 0) {
                # A duplicate with conflicting nonempty values needs human review.
                $conflictIssue = "Conflicting duplicate values: $($conflicts -join ', ')"
                $winner.Status = 'REVIEW'
                $winner.Issues = (@($winner.Issues, $conflictIssue) | Where-Object { $_ }) -join '; '
            }
            $duplicateAudit.Add([pscustomobject]@{
                Email = $winner.Email
                RemovedRow = $discarded.Data.SourceRow
                KeptRow = $winner.SourceRow
                Issues = (@($discarded.Data.Issues, $(if ($conflicts.Count) { $conflictIssue })) | Where-Object { $_ }) -join '; '
            })
        }
    }
    foreach ($record in ($records | Where-Object { -not $_.ValidEmail })) { $clean.Add($record.Data) }

    $result = @($clean | Sort-Object @{Expression = { Get-GroupName $_ }}, FullName, SourceRow)
    $flagged = @($result | Where-Object Status -eq 'REVIEW').Count
    $groups = @($result | Group-Object { Get-GroupName $_ } | Sort-Object Name)
    if ($source.Count -ne ($result.Count + $duplicateAudit.Count)) { throw 'Row reconciliation failed.' }

    # A standalone, escaped UTF-8 report. All retained records are shown.
    $html = [System.Text.StringBuilder]::new()
    $null = $html.AppendLine(@'
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>HR Staff Report</title>
<style>
body{font:15px/1.5 system-ui,Segoe UI,Arial,sans-serif;background:#f5f7fb;color:#172539;margin:0}
main{max-width:1250px;margin:auto;padding:32px}h1,h2,h3{line-height:1.2}h1{color:#183e65;font-size:32px}
.kpi{background:#e5effb;padding:16px;border-radius:8px;font-weight:600}table{border-collapse:collapse;width:100%;background:white;margin:12px 0 30px}
th,td{padding:8px;border:1px solid #dbe3eb;text-align:left;vertical-align:top;overflow-wrap:anywhere}
th{background:#183e65;color:white}tr.review{background:#fff2cc}small{color:#4b5b6d}
@media print {main{padding:0}th{color:black;background:white}table{break-inside:auto}}
</style></head><body><main><h1>HR Staff Report</h1>
<p>Monthly staff export: duplicate removal, normalisation and review.</p>
'@)
    $null = $html.AppendLine("<p class='kpi'>Rows in: $($source.Count) | Duplicates removed: $($duplicateAudit.Count) | Retained: $($result.Count) | Flagged as unrepairable: $flagged</p>")
    $null = $html.AppendLine('<h2>Department totals</h2><p>Totals include all retained records; salary totals include only valid numeric salaries. REVIEW records are included and identified separately.</p>')
    $null = $html.AppendLine('<table><thead><tr><th>Department</th><th>Staff rows</th><th>OK</th><th>Review</th><th>Salary total</th></tr></thead><tbody>')
    foreach ($group in $groups) {
        $review = @($group.Group | Where-Object Status -eq 'REVIEW').Count
        $ok = $group.Count - $review
        $name = Escape-Html $group.Name
        $salary = Format-SalaryTotal $group.Group
        $null = $html.AppendLine("<tr><td>$name</td><td>$($group.Count)</td><td>$ok</td><td>$review</td><td>$salary</td></tr>")
    }
    $totalSalary = Format-SalaryTotal $result
    $null = $html.AppendLine("<tr><th>Total</th><th>$($result.Count)</th><th>$($result.Count - $flagged)</th><th>$flagged</th><th>$totalSalary</th></tr></tbody></table>")
    $reportFields = @($headers + @('SourceRow', 'Status', 'Issues'))
    $null = $html.AppendLine('<h2>Staff by department</h2>')
    foreach ($group in $groups) {
        $null = $html.AppendLine("<h3>$(Escape-Html $group.Name) ($($group.Count))</h3><table><thead><tr>")
        foreach ($field in $reportFields) { $null = $html.Append("<th>$(Escape-Html $field)</th>") }
        $null = $html.AppendLine('</tr></thead><tbody>')
        foreach ($record in $group.Group) {
            if ($record.Status -eq 'REVIEW') { $null = $html.Append("<tr class='review'>") } else { $null = $html.Append('<tr>') }
            foreach ($field in $reportFields) { $null = $html.Append("<td>$(Escape-Html $record.$field)</td>") }
            $null = $html.AppendLine('</tr>')
        }
        $null = $html.AppendLine('</tbody></table>')
    }
    $null = $html.AppendLine('<h2>Duplicate audit</h2><p>Rows below were removed by normalised email. SourceRow numbers refer to data records after the CSV header (1-based).</p>')
    if ($duplicateAudit.Count -eq 0) {
        $null = $html.AppendLine('<p>No duplicate email records.</p>')
    } else {
        $null = $html.AppendLine('<table><thead><tr><th>Email</th><th>Removed row</th><th>Kept row</th><th>Issues on removed row</th></tr></thead><tbody>')
        foreach ($dup in ($duplicateAudit | Sort-Object RemovedRow)) {
            $null = $html.AppendLine("<tr><td>$(Escape-Html $dup.Email)</td><td>$($dup.RemovedRow)</td><td>$($dup.KeptRow)</td><td>$(Escape-Html $dup.Issues)</td></tr>")
        }
        $null = $html.AppendLine('</tbody></table>')
    }
    $null = $html.AppendLine('</main></body></html>')

    $null = New-Item -ItemType Directory -Path $outputPath -Force
    $result | Export-Csv -LiteralPath $cleanPath -NoTypeInformation -Encoding UTF8
    # Explicit UTF-8 output, portable across Windows PowerShell 5.1 and PowerShell 7.
    [System.IO.File]::WriteAllText($reportPath, $html.ToString(), [System.Text.UTF8Encoding]::new($false))
    Write-Output "Rows in: $($source.Count)"
    Write-Output "Duplicates removed: $($duplicateAudit.Count)"
    Write-Output "Rows flagged as unrepairable: $flagged"
    Write-Output "Rows exported: $($result.Count)"
    Write-Output "Clean CSV: $cleanPath"
    Write-Output "HTML report: $reportPath"
    exit 0
} catch {
    [Console]::Error.WriteLine("Build-StaffReport: $($_.Exception.Message)")
    exit 1
}
