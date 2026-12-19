# Diagnostic Transcript — Linux VM (Ubuntu Server, bash)

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `ip addr` | Active interface `enp0s3` with an IPv4 address in `10.0.2.0/24` | `enp0s3` is `UP` with `10.0.2.15/24` | Physical/virtual link and local IP configuration are up |
| `ping -c 2 10.0.2.2` | Reply from the VirtualBox NAT gateway | 2 packets transmitted, 2 received, `0% packet loss` | Local subnet and gateway are reachable; layers 1–2 are fine |
| `ping -c 2 8.8.8.8` | Reply from external IP | `connect: Network is unreachable` | Traffic cannot leave the local subnet — IPv4 routing issue |
| `ping -c 2 google.com` | Reply with `0% packet loss` | Replied over IPv6 (`2a00:1450:4001:c1f::8a`), `0% packet loss` | **Dead end:** IPv6 fallback masked the missing IPv4 route, so `ping google.com` alone did not catch the fault |
| `ip route` | A `default via 10.0.2.2 dev enp0s3` entry | Only local route `10.0.2.0/24`; no `default` route | Root symptom confirmed: the IPv4 default gateway route is missing |
| `sudo cat /etc/netplan/00-installer-config.yaml` | `dhcp4: true` or a valid `routes:` / `default` gateway block | `dhcp4: false` with static IP `10.0.2.15/24` and no gateway | Actual root cause: static Netplan config omitted the default gateway |
| `sudo netplan apply` | Netplan applies cleanly with `dhcp4: true` | Exited with no errors | Permanent fix applied in `/etc/netplan/00-installer-config.yaml` |
| `ip route`, `ping -c 2 8.8.8.8`, `ping -c 2 google.com` | Default route restored and `0% packet loss` | `default via 10.0.2.2` restored; IPv4 & DNS working | Fix verified immediately (`evidence/linux-after.txt`) |
| `uptime`, `ip route`, `ping -c 2 8.8.8.8`, `ping -c 2 google.com` | Route persists across reboot | `default via 10.0.2.2` still present; `0% packet loss` | Reboot persistence verified (`evidence/linux-after-reboot.txt`) |
