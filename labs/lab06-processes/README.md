# Lab 6 - Processes and Memory

## 1. One process, three tools (Windows)
* **Process:** notepad.exe
* **PID:** 9584
* **Task Manager (Memory):** 11.0 MB
* **Process Explorer (Working Set):** 38,324 K
* **Process Explorer (Private Bytes):** 18,120 K

**Why they disagree:** 
The tools measure different metrics. Task Manager shows the "Private Working Set" (memory exclusively used by Notepad in physical RAM). Process Explorer's "Working Set" includes both private memory AND shared memory (like shared Windows DLLs), while "Private Bytes" includes private memory that might be currently paged out to the disk.

## 2. Memory Pressure & OOM Killer (Linux)
When a system runs out of physical RAM, it starts moving inactive memory pages to the Swap space on the hard drive. 
During our test, the Python script consumed RAM faster than the system could manage. Once both physical RAM and Swap were 100% full, the system faced a critical crash. To prevent a kernel panic, the Linux OOM (Out Of Memory) Killer intervened. It calculated which process was causing the issue and forcefully sent a SIGKILL signal to the Python script, immediately freeing up the memory and restoring system stability.