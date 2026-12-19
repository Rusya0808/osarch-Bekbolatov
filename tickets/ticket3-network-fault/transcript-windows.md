# Diagnostic Transcript — Windows VM (`lab02-win11`, CMD)

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `netsh interface show interface` | Active network adapter listed as Connected | `Ethernet` is Connected (`Intel(R) PRO/1000 MT Desktop Adapter`) | Identified the exact adapter name (`192.168.8.83`) |
| `ping -n 2 8.8.8.8` | Reply from external IPv4 | 2 sent, 2 received, `0% loss` (116–129 ms) | Raw IPv4 reachability works; not a total internet outage |
| `ping -n 2 google.com` | Reply with `0% loss` | Google replied over IPv6 (`2a00:1450:4001:c25::66`), `0% loss` | **Dead end:** IPv6 path masked the broken IPv4 DNS server |
| `ipconfig /all` | Automatic DNS server from DHCP | Static DNS `192.0.2.1` + IPv6 gateway `fe80::fee4:aaa6:c4f0:8bd%14` | The configured IPv4 DNS server is invalid on `Ethernet` |
| `nslookup google.com 192.0.2.1` | Resolved answer from configured DNS | `DNS request timed out` (2s timeout) | Confirmed `192.0.2.1` cannot resolve queries (`evidence/windows-before.txt`) |
| `netsh interface ip set dns name="Ethernet" source=dhcp` | Adapter switches back to DHCP DNS | Completed without errors | Permanent fix applied to interface configuration |
| `ipconfig /flushdns` | DNS resolver cache cleared | `Successfully flushed the DNS Resolver Cache.` | Recorded observed cache-flush output before re-checking resolution |
| `nslookup google.com` | Valid DNS server responds | Answered by `homerouter.cpe` (`192.168.8.1`) with IPv6 & IPv4 records | Name resolution restored |
| `ping -n 2 google.com` | Reply with `0% loss` | 2 sent, 2 received, `0% loss` (108–132 ms) | Full verification saved in `evidence/windows-after.txt` |
| `systeminfo`, `ipconfig /all`, `ping`, `nslookup` (after reboot) | DHCP DNS persists across reboot | `192.168.8.1` (`homerouter.cpe`) retained; `0% loss` | Reboot persistence verified (`evidence/windows-after-reboot.txt`) |
