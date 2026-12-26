# Ticket 4 — HR staff CSV report

## Purpose
A reusable PowerShell tool for HR's monthly staff export. It imports the original
CSV, cleans fields, removes duplicate emails, keeps unrepairable records
with explicit review flags, and produces a clean CSV and department report.

## Requirements and usage
- Windows PowerShell 5.1 or PowerShell 7+ (Windows/Linux/macOS).
- A UTF-8, comma-delimited CSV with these headers:
  `EmployeeID,FullName,Email,Department,Position,HireDate,Salary`.
- Run from this ticket directory (or supply other input/output paths).
  No machine-specific paths are embedded in the script.

In PowerShell:

```powershell
Get-Help .\Build-StaffReport.ps1 -Full
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
```

If Windows PowerShell reports that script execution is disabled, review the
script and follow your institution's execution policy. For the supplied trusted
script, where permitted, a one-process invocation is:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Get-Help .\Build-StaffReport.ps1 -Full"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
```

This option applies only to the launched process, not the machine's permanent
execution policy.

For next month's export, pass the new CSV path and the desired output
directory. The script creates the output directory if it does not exist.
It does not change the raw input. Running again replaces the two generated
outputs.

## Cleaning rules
- Names: collapse repeated whitespace, trim leading/trailing spaces and
  normalise case with Unicode-aware title casing.
- Emails: trim, lowercase, and validate a basic email structure. Duplicate
  valid emails are compared case-insensitively. Keep the record with the
  fewest validation issues; if tied, keep the earlier record. Removed rows
  and their retained counterparts are listed in the HTML duplicate audit.
  Conflicting nonempty values are flagged for human review. A missing or
  invalid email cannot reliably identify a duplicate, so it is retained.
- Departments: map `IT`, `I.T.`, and `Information Technology` to `IT`;
  `HR` and `Human Resources` to `HR`; `FIN` and `Finance` to `Finance`;
  `Ops` and `Operations` to `Operations`; normalise `Sales`. Preserve
  other department names with normalised spacing/case.
- Hire dates: accept ISO (`yyyy-MM-dd`), dotted day-month-year
  (`d.M.yyyy`) and slash month-day-year (`M/d/yyyy`), as used in the
  supplied data. For example, `4/12/2022` = April 12, 2022. Export dates
  as `yyyy-MM-dd`. Impossible dates such as `31.02.2023` stay in the CSV
  with a review flag instead of inventing a date.
- Required values: EmployeeID, FullName, Email, Department, Position,
  HireDate and Salary. Blank values, malformed emails, invalid dates
  and invalid/negative salaries are flagged. Values that cannot be
  repaired are retained for HR to resolve.
- Output columns: source fields plus `SourceRow` (1-based record index
  after the header), `Status` (`OK` or `REVIEW`) and `Issues`.
- The HTML report shows all retained staff by department, counts and
  salary totals, highlighted review rows, and the duplicate audit. Salary
  totals include only valid numeric values, without assuming a currency.

## Results on the supplied unmodified export
| Metric | Count |
| --- | ---: |
| Rows imported | 47 |
| Duplicates removed | 5 |
| Rows exported | 42 |
| OK | 38 |
| REVIEW (unrepairable) | 4 |

The four review records have a missing email, a missing department, a missing name,
and an impossible hire date. No distinct staff record is silently dropped.

| Department | Retained records | Salary total |
| --- | ---: | ---: |
| IT | 11 | 6,180,000 |
| Finance | 8 | 4,110,000 |
| Sales | 8 | 3,590,000 |
| HR | 7 | 2,850,000 |
| Operations | 7 | 3,220,000 |
| Missing department | 1 | 450,000 |
| **Total** | **42** | **20,400,000** |

## Evidence and portability
- `evidence/get-help-output.txt`: actual PowerShell Get-Help output.
- `evidence/missing-file-error.txt`: actual missing-file diagnostic and
  non-zero exit code.
- `evidence/run-on-another-machine.txt`: actual independent cloud Linux
  PowerShell 7.4.6 run from a different directory with spaces. The output
  files matched the normal run byte-for-byte. Windows PowerShell 5.1.22621.4249 was also verified on the submitter's actual Windows laptop with result 47/5/4/42 and exit 0; the genuine local Get-Help and missing-file test were appended to their respective evidence files. Windows and Linux outputs can differ in line endings and UTF-8 byte-order marks, but the record counts and content checks agree. **Neither run is the partner's
  run required by the assignment. Obtain and append or replace with the
  genuine output from the partner's machine before submission.**

Partner: copy the ticket folder to your own machine, open PowerShell in
that folder, and run:

```powershell
$PSVersionTable | Out-String | Out-File .\evidence\run-on-another-machine.txt -Encoding utf8
Get-Location | Out-String | Out-File .\evidence\run-on-another-machine.txt -Append -Encoding utf8
$run = powershell.exe -NoProfile -File .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output 2>&1
$exitCode = $LASTEXITCODE
$run | Out-File .\evidence\run-on-another-machine.txt -Append -Encoding utf8
$run
"Exit code: $exitCode" | Out-File .\evidence\run-on-another-machine.txt -Append -Encoding utf8
```

If the partner uses PowerShell 7 instead, replace `powershell.exe` with
`pwsh`. Expected counts: 47 imported, 5 duplicates removed, 4 flagged,
42 exported; expected exit code: 0. Record the actual output, not the
expected numbers. Return the evidence file to the submitter.

A missing input file should produce a single clear diagnostic and exit 1:

```powershell
powershell.exe -NoProfile -File .\Build-StaffReport.ps1 -InputPath .\input\not-present.csv -OutputDir .\output
$LASTEXITCODE
```

## Files
- `input/staff-raw.csv`: original HR export (unchanged).
- `Build-StaffReport.ps1`: portable tool.
- `output/staff-clean.csv`: cleaned and flagged records.
- `output/staff-report.html`: department totals, staff lists, review flags,
  and duplicate audit; open locally in any web browser.
- `evidence/`: authentic command outputs as described above.
