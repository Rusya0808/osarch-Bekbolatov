# Lab 10 — The fleet report

## How to run it

Requires **PowerShell 7** (`pwsh`) on Windows (uses `Get-CimInstance` and `Get-Uptime`; Linux/macOS fallback is also included).

Run from any directory using the full path:

```powershell
pwsh -ExecutionPolicy Bypass -File 'C:\Users\user\Desktop\osarch-Bekbolatov\labs\lab10-pipeline\scripts\Get-FleetReport.ps1'
```

The script reads `input/staff.csv` and `input/inventory.csv`, collects live metrics from the local machine (`DESKTOP-I9O0DMP`), and writes `output/fleet-clean.csv` and `output/fleet-report.html`.

## What was wrong with the input

| Problem | How I found it | Rows | What the script does |
|---|---|---|---|
| Duplicate `EmployeeId` (`E1007` exact; `E1015` differs in name case & trailing space) | `Import-Csv input/staff.csv \| ForEach-Object { $_.EmployeeId.Trim() } \| Group-Object \| Where-Object { $_.Name -and$_.Count -gt 1 }` | 2 duplicate rows | Normalises `EmployeeId` first, keeps the first occurrence, removes and counts the 2 duplicates |
| Inconsistent `Department` names (`it`, `I.T.`, `Information Technology`, `' finance '`, `FIN`, `Human Resources`, `'sales '`) | `Import-Csv input/staff.csv \| Group-Object Department -CaseSensitive` | 8 | Trims whitespace and maps every known variant via a lookup table to `IT`, `Finance`, `HR`, `Sales`, or `Logistics` |
| Leading/trailing spaces in `Department` and `FullName` | `Import-Csv input/staff.csv \| Where-Object { $_.Department -ne$_.Department.Trim() -or $_.FullName -ne$_.FullName.Trim() }` | 3 | Trims all string fields before validation and deduplication |
| Uppercase email (`A.Tulegenova@INNOTECH.KZ`) | `Import-Csv input/staff.csv \| Where-Object { $_.Email -cne$_.Email.ToLower() }` | 1 | Converts all emails to lowercase |
| Unambiguous `dd.MM.yyyy` dates (`15.03.2020`, `01.07.2021`, `22.11.2019`) | `Import-Csv input/staff.csv \| Where-Object { $_.HireDate -notmatch '^\d{4}-\d{2}-\d{2}$' }` | 3 | Parses strictly with `[datetime]::TryParseExact` (`dd.MM.yyyy`) and outputs `yyyy-MM-dd` |
| Ambiguous or impossible dates (`03/04/2023` in `E1011`; `2023-02-30` in `E1018`) | Same filter + `TryParseExact` check against `yyyy-MM-dd` and `dd.MM.yyyy` | 2 | Cannot be safely repaired; flagged with `invalid HireDate` |
| Empty required fields (`EmployeeId` on Arman Dzhaksybekov; `Department` on `E1017`; `Hostname` on `E1014`) | `Import-Csv input/staff.csv \| Where-Object { -not $_.EmployeeId -or -not $_.FullName -or -not$_.Department -or -not $_.HireDate -or -not$_.Hostname }` | 3 | Keeps the row and flags it (`missing EmployeeId`, `missing Department`, `missing Hostname`) |
| Hostname missing from `inventory.csv` (`ALM-SAL-04`, `ALM-FIN-05`, `ALM-HR-03`) | Compared trimmed staff hostnames against `inventory.csv` + live hostname | 3 | Keeps the row and flags it with `no machine report` |
| Machines in `inventory.csv` with no staff owner (`ALM-OLD-07`, `ALM-MTG-01`) | Filtered `inventory.csv` hostnames not present in `staff.csv` | 2 machines | Listed in a dedicated "Machines With No Owner" section in the HTML report |

## Rows

* **Rows in:** 25
* **Duplicates removed:** 2 (`E1007`, `E1015`)
* **Rows flagged:** 6 (`E1011`, `E1014`, missing-ID row for Arman Dzhaksybekov, `E1017`, `E1018`, `E1019`)
* **Rows OK:** 17
* **Check:** `25 = 17 + 6 + 2` (every input row is accounted for; no rows dropped silently)

## What did not work the first time

* Running the script directly in Windows PowerShell 5.1 failed because `ExecutionPolicy` was `Undefined` and PowerShell 7 (`pwsh`) was not installed yet; installing PowerShell 7 via `winget` and running with `pwsh -ExecutionPolicy Bypass -File ...` resolved both issues.
* Running `Group-Object Department` without `-CaseSensitive` merged `IT` with `it` and `Finance` with `finance`, hiding case inconsistencies until `-CaseSensitive` was added.
* Comparing `FreeDiskGB` directly as strings from `Import-Csv` caused `"7.8" -lt 10` to evaluate incorrectly; casting with `[double]::Parse(..., InvariantCulture)` fixed both the numeric comparison and locale decimal handling.
* Using `TryParseExact` with `InvariantCulture` instead of `[datetime]` was necessary so `2023-02-30` and `03/04/2023` were reliably rejected regardless of Windows regional settings.
