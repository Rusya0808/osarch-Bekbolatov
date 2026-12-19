# Ticket 3 — Network Fault Diagnosis ("The intern cannot see the shared folder")

## 1. The request, as received

> **From:** Madina S. (Accounts)  
> **Subject:** internet not working on the new machines  
> The intern cannot open the shared folder and says the internet is broken. I checked on my machine and everything is fine. Both new computers have the problem. It was working on Friday. Please fix today, we have reporting.

## 2. The real request

Madina's message leaves out critical diagnostic details and makes two incorrect assumptions:

* **What was left out:** The request does not name the hostnames or IP addresses of the two new machines, does not state which operating systems they run, does not give the UNC path or server name of the shared folder, and does not include the exact error message the intern saw.
* **What was assumed instead:** I assumed the two machines are the VirtualBox VMs (`Ubuntu Server`, `enp0s3` and `lab02-win11`, `Ethernet`), and that restoring IPv4 routing and DNS resolution is the prerequisite for reaching both the internet and any internal shared folder by hostname. Because no shared folder path was provided, SMB share access itself could not be tested directly.
* **Where the request itself was wrong:**
  1. It framed the issue as a single "internet is broken" outage affecting both machines identically, when **each machine had a different fault** (missing IPv4 default route on Linux; invalid static IPv4 DNS server `192.0.2.1` on Windows).
  2. Neither machine had a complete internet outage — on Linux, IPv6 still reached `google.com`, and on Windows, raw IPv4 (`ping 8.8.8.8`) and IPv6 connectivity to `google.com` continued working.

## 3. Solution, verification, and shell comparison

Both machines were diagnosed and repaired strictly from the command line (`bash` on Ubuntu Server VM, `CMD` on `lab02-win11` VM), with every before-and-after output saved as labelled text files in `evidence/`:

* **Linux VM (`transcript-linux.md`):** `ip route` showed no IPv4 `default` route because `/etc/netplan/00-installer-config.yaml` had `dhcp4: false` without a gateway. `ping -c 2 8.8.8.8` failed with `Network is unreachable`, while `ping -c 2 google.com` still succeeded over IPv6 (a misleading dead end). Restoring `dhcp4: true` and running `sudo netplan apply` permanently restored `default via 10.0.2.2`, verified immediately (`evidence/linux-before.txt`, `evidence/linux-after.txt`) and after a reboot (`evidence/linux-after-reboot.txt`).
* **Windows VM (`transcript-windows.md`):** `ipconfig /all` on `lab02-win11` (`Ethernet`) revealed a static invalid IPv4 DNS server (`192.0.2.1`) while `ping 8.8.8.8` and IPv6 `ping google.com` succeeded. Querying the configured server directly with `nslookup google.com 192.0.2.1` confirmed `DNS request timed out`. Switching the adapter back to DHCP DNS via `netsh interface ip set dns name="Ethernet" source=dhcp` and flushing the cache restored `192.168.8.1` (`homerouter.cpe`), verified before reboot (`evidence/windows-before.txt`, `evidence/windows-after.txt`) and after a reboot (`evidence/windows-after-reboot.txt`).
* **Which shell made the search easier:** `bash` on Linux made the search noticeably easier. Commands like `ip addr` and `ip route` produce compact, scannable output that immediately exposed the missing `default` route, and the entire network configuration lives in one readable YAML file (`/etc/netplan/00-installer-config.yaml`). In Windows `CMD`, `ipconfig /all` dumps verbose blocks for every adapter, and `netsh` requires the exact interface name (`"Ethernet"`).

## 4. Decisions and trade-offs

* **Linux — Netplan (`dhcp4: true`) vs. temporary `sudo ip route add default via 10.0.2.2`:** Adding the route directly with `ip route add` is faster, but it only modifies the kernel's in-memory routing table and disappears on reboot. Fixing `/etc/netplan/00-installer-config.yaml` and running `sudo netplan apply` ensures the fix survives restarts (`evidence/linux-after-reboot.txt`).
* **Windows — `source=dhcp` vs. hardcoding a static public DNS (`8.8.8.8`):** Hardcoding `8.8.8.8` would fix public browsing, but it would break internal office name resolution (such as an internal file server hosting the Accounts shared folder). Restoring `source=dhcp` ensures the machine receives the office router's internal DNS settings automatically and survives reboots (`evidence/windows-after-reboot.txt`).

## 5. What I would do differently

On both machines, IPv6 connectivity masked the broken IPv4 configuration during initial `ping google.com` tests and created dead ends. Next time I will test IPv4 explicitly (`ping -4`, `ip route`, and querying the configured DNS server directly with `nslookup <host> <dns-ip>`) before drawing conclusions, and I will ask Madina for the exact shared folder UNC path up front so I can verify SMB access directly after fixing the network.
