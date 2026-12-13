# Lab 9 — The help-system scavenger hunt

## Q1
**Answer:** `Stop-Service` stops a running service, and the `-Force` parameter stops it even when other services depend on it.
**Path:** `Get-Command *service*` → `Get-Help Stop-Service -Examples` → `Get-Help Stop-Service -Parameter Force`

## Q2
**Answer:** `Get-Command -Noun Process`
**Path:** `Get-Help Get-Command` (no example for filtering by noun) → `Get-Help Get-Command -Parameter Noun` → `Get-Command -Noun Process`

## Q3
**Answer:** `-Recurse` makes `Get-ChildItem` search into subfolders, and `-Depth` limits how many levels deep it goes.
**Path:** `Get-Help Get-ChildItem -Full` → `Get-Help Get-ChildItem -Parameter Recurse` → `Get-Help Get-ChildItem -Parameter Depth`

## Q4
**Answer:** `Get-ChildItem -Hidden -File` (or `Get-ChildItem -Attributes Hidden,!Directory`). Adding `-File` excludes hidden directories so only hidden files are listed.
**Path:** `Get-Help Get-ChildItem -Examples` (showed `-Force`, which includes non-hidden items) → `Get-Help Get-ChildItem -Parameter Hidden` (includes hidden folders too) → `Get-Help Get-ChildItem -Parameter File`

## Q5
**Answer:** `?` is `Where-Object`, `%` is `ForEach-Object`, and `sort` is `Sort-Object`.
**Path:** `Get-Command *alias*` → `Get-Alias '?'` → `Get-Alias '%'` → `Get-Alias sort`

## Q6
**Answer:** `Get-Content` with the `-Tail 10` parameter.
**Path:** `Get-Command *Content*` → `Get-Help Get-Content -Examples` → `Get-Help Get-Content -Parameter Tail`

## Q7
**Answer:** `about_Comparison_Operators` explains comparison operators, and `-ceq` tests equality case-sensitively.
**Path:** `Get-Help about_*comparison*` → `Get-Help about_Comparison_Operators`

## Q8
**Answer:** `WorkingSet` (alias `WS`) or `WorkingSet64` holds the working set memory used by a process (in bytes). Found by piping `Get-Process` into `Get-Member` and filtering property names.
**Path:** `Get-Process | Get-Member -MemberType Properties` → `Get-Process | Get-Member -Name *Working*`

## Q9
**Answer:** `Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First 5 -Property Name, CPU`
**Path:** `Get-Help Sort-Object -Parameter Descending` → `Get-Help Select-Object -Parameter First` → `Get-Help Select-Object -Parameter Property`

## Q10
**Answer:** `Test-Connection` checks whether a TCP port on another host is open in PowerShell 7, and `-TcpPort` takes the port number (on Windows, `Test-NetConnection -Port` also works).
**Path:** `Get-Command *Test*` → `Get-Help Test-Connection -Examples` → `Get-Help Test-Connection -Parameter TcpPort`

## Q11
**Answer:** `Import-Csv` reads a CSV file into objects, and `-Delimiter ';'` lets it read a semicolon-separated file.
**Path:** `Get-Command *Csv*` → `Get-Help Import-Csv -Examples` → `Get-Help Import-Csv -Parameter Delimiter`

## Q12
**Answer:** Current execution policy on this machine:
```text
        Scope ExecutionPolicy
        ----- ---------------
MachinePolicy       Undefined
   UserPolicy       Undefined
      Process       Undefined
  CurrentUser       Undefined
 LocalMachine       Undefined
```
The `about_Execution_Policies` topic explains all scopes.
**Path:** `Get-Command *ExecutionPolicy*` → `Get-Help Get-ExecutionPolicy -Examples` → `Get-ExecutionPolicy -List` → `Get-Help about_Execution_Policies`

## Q13
**Answer:** `Get-WinEvent -LogName System -MaxEvents 20`
**Path:** `Get-Command *Event*` → `Get-Help Get-WinEvent -Examples` → `Get-Help Get-WinEvent -Parameter MaxEvents`

## Q14
**Answer:** `Get-Date` returns a `System.DateTime` object, and the `AddDays(30)` method gives the date 30 days from now: `(Get-Date).AddDays(30)`.
**Path:** `Get-Date | Get-Member` → `Get-Date | Get-Member -MemberType Method -Name *Day*`

## Q15
**Answer:** `-WhatIf` shows what a cmdlet would do without executing it, and it is documented in `about_CommonParameters`.
**Path:** `Get-Help Stop-Service -Parameter WhatIf` → `Get-Help about_CommonParameters`

---

## CMD Equivalents

### Q1 — Stop a running service (even with dependencies)
* **CMD command:** `net stop <service>` stops a running service, and `sc stop <service>` sends a STOP request to a service. However, neither `net help stop` nor `sc /?` documents a parameter to force-stop a service when other services depend on it (no documented equivalent to PowerShell's `-Force`).
* **Path:** `help` → `net help` → `net help stop` → `sc /?`

### Q3 — List subfolders and limit depth
* **CMD command:** `dir /s` lists files in all subfolders, but CMD has **no built-in equivalent to `-Depth`**.
* **Path:** `help` → `dir /?` (checked every listed switch; `/S` enables recursion, and no switch controls recursion depth).

### Q9 — Top 5 processes by CPU (Name and CPU only)
* **CMD command:** **No direct built-in equivalent.** `tasklist` can list running processes, and `/v` shows `CPUTIME`, but `tasklist /?` provides no parameter to sort by CPU, select only two columns, or take the top 5 rows without external parsing.
* **Path:** `help` → `tasklist /?` (checked `/FI` filters and `/FO` formats; no sorting or column-selection options exist).

---

## Which shell was harder, and why?

CMD was significantly harder to get answers out of than PowerShell. In PowerShell, `Get-Command *keyword*`, `Get-Help -Parameter`, and `Get-Member` form a searchable system where every parameter has a full description, type, and working examples. For Q3, `Get-Help Get-ChildItem -Full` immediately explained both `-Recurse` and `-Depth` in plain English, whereas `dir /?` in CMD dumped a dense wall of single-letter switches with no examples and no mention of depth, forcing me to read every line just to establish that no depth limit exists. The gap became even clearer in Q9: PowerShell objects let me inspect properties with `Get-Member` and chain `Sort-Object` and `Select-Object`, while `tasklist /?` only outputs flat text tables with no built-in way to sort by CPU or pick specific columns.
