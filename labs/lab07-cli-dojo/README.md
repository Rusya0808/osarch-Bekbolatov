# Lab 07 — Windows Command Line (CLI Dojo)

## Environment & Execution Metadata

- **Date:** `2026-11-29` (`11/29/2026`)
- **Time (Start – End):** `19:23 – 20:09` (`7:23 PM – 8:09 PM`, start timestamp in `notes.txt`: `19:23:31.44`)
- **Virtual Machine:** VirtualBox (`lab02-win11`)
- **User:** `lab02-win11\rusya`
- **OS:** `Microsoft Windows 11 Enterprise Evaluation` (`10.0.26300 N/A Build 26300`)
- **Working Directory:** `C:\dojo`

---

## Completed Challenges (01–20)

| # | Task | Command | Key Output / Result | Screenshot |
|---|------|---------|---------------------|------------|
| 01 | Verify working directory | `cd` | `C:\dojo` | `evidence/screenshots/ch01.png` |
| 02 | Display hostname and current user | `hostname & whoami` | `lab02-win11` / `lab02-win11\rusya` | `evidence/screenshots/ch02.png` |
| 03 | Create subdirectories | `mkdir C:\dojo\logs\old C:\dojo\backup` | Created `logs\old` and `backup` | `evidence/screenshots/ch03.png` |
| 04 | Write start message and time to `notes.txt` | `(echo dojo started& echo %time%) > C:\dojo\notes.txt & type C:\dojo\notes.txt` | `dojo started` / `19:23:31.44` | `evidence/screenshots/ch04.png` |
| 05 | Locate `ping` executable | `where ping` | `C:\Windows\System32\PING.EXE` | `evidence/screenshots/ch05.png` |
| 06 | Filter IPv4, Gateway, and DNS | `ipconfig /all \| findstr /C:"IPv4 Address" /C:"Default Gateway" /C:"DNS Servers"` | IPv4: `192.168.8.50`, DNS: `192.168.8.1` | `evidence/screenshots/ch06.png` |
| 07 | Count running processes | `tasklist /nh \| find /c /v ""` | `147` | `evidence/screenshots/ch07.png` |
| 08 | Start Notepad, find PID, and terminate | `start notepad.exe` / `taskkill /pid 4916 /f` | `SUCCESS: The process with PID 4916 has been terminated.` | `evidence/screenshots/ch08.png` |
| 09 | Export process list to `procs.txt` | `tasklist > C:\dojo\procs.txt & dir C:\dojo\procs.txt` | `procs.txt` (`11,546 bytes`) | `evidence/screenshots/ch09.png` |
| 10 | Copy `app.log` to `backup` | `copy C:\dojo\logs\app.log C:\dojo\backup\app.log` | `1 file(s) copied.` | `evidence/screenshots/ch10.png` |
| 11 | Sort `scores.txt` in descending order | `sort /r C:\dojo\scores.txt` | `95 aidos` ... `61 bekzat` | `evidence/screenshots/ch11.png` |
| 12 | Filter `ERROR` entries in `app.log` | `findstr "ERROR" C:\dojo\logs\app.log` | 7 `ERROR Failed to connect to database` lines | `evidence/screenshots/ch12.png` |
| 13 | Count `INFO`, `WARN`, and `ERROR` lines | `find /c "INFO" ... & find /c "WARN" ... & find /c "ERROR" ...` | `INFO: 30`, `WARN: 4`, `ERROR: 7` | `evidence/screenshots/ch13.png` |
| 14 | Test local loopback connectivity | `ping -n 2 127.0.0.1` | `Sent = 2, Received = 2, Lost = 0 (0% loss)` | `evidence/screenshots/ch14.png` |
| 15 | List listening TCP ports | `netstat -ano \| findstr "LISTENING"` | Active `LISTENING` ports and PIDs | `evidence/screenshots/ch15.png` |
| 16 | Find all `.log` files recursively | `dir /s /b C:\dojo\*.log` | `C:\dojo\backup\app.log`, `C:\dojo\logs\app.log` | `evidence/screenshots/ch16.png` |
| 17 | Move backup log to `logs\old` | `move C:\dojo\backup\app.log C:\dojo\logs\old\app.log` | `1 file(s) moved.` | `evidence/screenshots/ch17.png` |
| 18 | Display directory tree with files | `tree C:\dojo /f /a` | Full ASCII tree of `C:\dojo` | `evidence/screenshots/ch18.png` |
| 19 | Display OS name and version | `systeminfo \| findstr /B /C:"OS Name" /C:"OS Version"` | `Microsoft Windows 11 Enterprise Evaluation` (`10.0.26300 N/A Build 26300`) | `evidence/screenshots/ch19.png` |
| 20 | Remove `procs.txt` and verify directory | `del C:\dojo\procs.txt & dir /b C:\dojo` | Remaining: `backup`, `evidence`, `logs`, `notes.txt`, `scores.txt` | `evidence/screenshots/ch20.png` |

---

## Evidence

- Combined command output log (`#01`–`#20`): [`evidence/output-all-challenges.txt`](evidence/output-all-challenges.txt)
- Screenshots of all 20 challenges executed inside the VirtualBox VM: `evidence/screenshots/ch01.png` – `evidence/screenshots/ch20.png`