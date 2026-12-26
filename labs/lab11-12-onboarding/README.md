# Labs 11 + 12 — One tool, two shells, one new employee

## 1. How to run it

| Entry | bash (Linux) | PowerShell (Windows, as Administrator for NewUser) |
|---|---|---|
| Menu | `./scripts/tool.sh` | `.\scripts\tool.ps1` |
| 1. Disk usage | `./scripts/tool.sh disk` | `.\scripts\tool.ps1 -Action Disk` |
| 2. Who is logged on | `./scripts/tool.sh users` | `.\scripts\tool.ps1 -Action Users` |
| 3. Check account | `./scripts/tool.sh check dabenova` | `.\scripts\tool.ps1 -Action Check -UserName dabenova` |
| 4. Onboard user | `sudo ./scripts/tool.sh newuser dabenova` | `.\scripts\tool.ps1 -Action NewUser -UserName dabenova` |

## 2. End state

| Item | Linux | Windows | Why |
|---|---|---|---|
| Account | `dabenova` | `dabenova` | Unique login name for the new employee across both OSes. |
| Groups | private group `dabenova` + `staff` | `Users` + `staff` | Private group isolates personal files; Users provides standard Windows access; staff provides shared resource access without admin rights. |
| Administrator rights | not in `sudo` | not in `Administrators` | Enforces least privilege so a compromised or mistyped session cannot alter system configuration. |
| Home directory | `/home/dabenova`, mode `750` | — (created at first logon) | `750` (`rwx` owner, `r-x` group, `---` others) hides private files from other local users while allowing controlled group traversal. |
| Password | set interactively, `chage -d 0` | set interactively, `/logonpasswordchg:yes` | Avoids hardcoded secrets and forces the employee to set their own password on first sign-in. |

## 3. Which shell was easier

* **Disk:** `bash` was slightly easier because `df -h` prints one compact table per filesystem, whereas `Get-PSDrive -PSProvider FileSystem` mixes provider metadata with sizes.
* **Users:** Both were straightforward for basic checks, though `who` gave clean single-line session output while `quser` formatting depended on terminal width.
* **Check:** `bash` was easier because `id dabenova` prints the UID, GID, and all groups on one concise line, whereas `net user dabenova` required scanning multi-line sections.
* **NewUser:** `bash` was cleaner for scripting the group/home/expiry steps in one flow, whereas PowerShell needed explicit `LocalAccounts` module handling and SID lookup for the localized `Users` group.

## 4. What did not work the first time

* Calling `check` without a second argument under `set -u` initially risked an unbound variable error until guarded with `${2:-}` and regex validation.
* `New-LocalUser` / `Get-LocalGroup` behavior varies across PowerShell hosts and OS locales, so the script checks for the module and resolves the `Users` group via SID `S-1-5-32-545`.
* Temporary helper scripts like `run-linux.sh` were kept out of the final repository submission, and password output must be removed from transcripts before committing.
* Keep `tool.sh` on LF line endings and make it executable with `chmod +x scripts/tool.sh`.
* PowerShell validates the action in an internal ValidateSet parameter inside try/catch: direct validation at script parameter binding would prevent the custom exit code 2. Windows PowerShell 5.1 (64-bit) is recommended for local account management.