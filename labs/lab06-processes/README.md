# Lab 6 - Processes and Memory

## 1. One Process, Three Tools (Windows & Linux)

**Process Matching Note:**  
Because VirtualBox Guest Additions (`VBoxService`) are not installed on the Ubuntu Server guest, the Windows background system service `VBoxService.exe` (running under `SYSTEM`) was matched to an equivalent core background system daemon on Linux: `systemd-journald` (running under `root`).

| Tool | OS | Process | PID | Parent (PPID) | Memory | Handles / FDs |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Task Manager** | Windows 11 | `VBoxService.exe` | 1792 | N/A *(not shown)* | 1,300 K *(Active Private Working Set)* | 222 |
| **Process Explorer / PowerShell** | Windows 11 | `VBoxService.exe` | 1792 | `services.exe` (824) | Working Set: 10,604 KB<br>Private Bytes: 2,784 KB | 222 |
| **`htop` + `/proc`** | Ubuntu Server | `systemd-journald` | 527 | `systemd` (1) | RES: 17,320 KB (~16.9 MB) | 35 *(from `/proc/527/fd`)* |

**Why they disagree:**  
The tools measure different memory metrics. Task Manager shows the Active Private Working Set (private memory currently resident in physical RAM). Process Explorer / PowerShell's Working Set (`10,604 KB`) includes both private memory and shared memory (such as shared Windows DLLs), while Private Bytes (`2,784 KB`) represents all private memory committed by the process, including pages that may be paged out to disk.

---

## 2. Memory Pressure & OOM Killer (Linux)

To observe memory exhaustion safely, a `python3` allocation script was executed on the Ubuntu Server guest while `free -h` snapshots were recorded before, during, and after the spike (full raw outputs are attached in `memory-pressure.txt`).

* **Before load:** Total RAM `1.6Gi`, Used `387Mi`, Available `1.2Gi`, Swap `0B` used out of `2.0Gi`.
* **During load:** Memory consumption grew rapidly until available RAM was exhausted, triggering the Linux OOM killer.
* **Kernel log evidence (`kernel-log-extract.txt`):**
  * `python3 invoked oom-killer`
  * `Out of memory: Killed process 2253 (python3) total-vm:3505868kB, anon-rss:1409248kB, file-rss:2388kB, oom_score_adj:0`
* **After OOM termination:** The memory allocated by `python3` was immediately reclaimed by the kernel, and the system remained responsive.

**How the OOM Killer works:**  
When physical RAM and Swap are exhausted, the Linux kernel invokes the OOM (Out Of Memory) Killer to reclaim memory and prevent the system from hanging or becoming completely unresponsive (rather than to prevent a kernel panic). The OOM Killer does not calculate which process "caused" a memory leak; instead, it selects the process with the highest `oom_score` (primarily determined by its memory footprint and `oom_score_adj`), which is usually—but not always—the culprit, and terminates it with `SIGKILL`.

---

## 3. Windows Event Log Check (Step 5 — Event ID 2004)

The Windows `System` event log on the guest VM was queried for Event ID `2004` (`Resource-Exhaustion-Detector`).

* **Result:** Only one Event ID `2004` entry was present, originating from `Microsoft-Windows-Setup` (*"Successfully logged OS information"*). No `Resource-Exhaustion-Detector` events were recorded on the system at the time of inspection.