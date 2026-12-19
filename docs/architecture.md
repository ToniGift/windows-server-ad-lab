# Architecture and provisioning

```mermaid
flowchart TB
  subgraph host["Laptop · VirtualBox"]
    subgraph net["Internal Network: labnet"]
      D["DC01 · 192.168.10.10/24"]
      C["CLIENT01 · DHCP 192.168.10.100–150"]
      E["ELASTIC01 · 192.168.10.20/24"]
      C <-->|"AD/DNS/DHCP/SMB"| D
      D -->|"Fleet 8220 / Elasticsearch 9200 TLS"| E
    end
  end
```

## Guests

| Guest | OS | vCPU | RAM | Disk | Address |
| --- | --- | --- | --- | --- | --- |
| DC01 | Server 2022 Evaluation Core (tested) or Desktop Experience | 2 | 4 GB | 60 GB + backup disk | .10 |
| CLIENT01 | Windows 10/11 Pro or Enterprise | 2 | 4 GB | 64 GB | DHCP |
| ELASTIC01 | Ubuntu Server LTS | 2–4 | 8 GB | 80 GB | .20 |

A 24–32 GB laptop is preferable for concurrent Elastic operation; shut down
unused guests if necessary. Adjust resources to supported minimums. Use
legitimate evaluation media and licensing. Windows Home cannot join AD.

## Network and isolation

- For each VM, choose **Internal Network**, name `labnet`, adapter 1.
- Do not use Bridged or Host-only networking for the lab. No default gateway
  on the isolated adapters. The server and Ubuntu use static IPv4 addresses.
- Disable VirtualBox DHCP for this network if separately configured; DC01
  must be the only DHCP server on labnet.
- For installation/update downloads use a temporary NAT adapter on Ubuntu
  or a guest before domain promotion. Remove it before starting the lab;
  transfer offline installers using removable media or a read-only share.
- Set UTC-consistent guest clocks and correct local timezone. The Windows
  domain member normally follows domain time. Do not rely on internet NTP
  when genuinely isolated.
- DC01 is also a file server and DHCP server solely to minimize laptop VM
  count; use separate servers and redundancy in a real environment.

Name the client CLIENT01 during installation or rename it and reboot before
joining. Use English-language Windows installations for documented event
and auditpol labels.

Before 01, run `Get-NetAdapter` in the server console; identify labnet's
adapter. Supply its alias to 01. Before 07, add and verify a separate empty virtual disk, initialize it, format
NTFS and give it drive letter E (or specify another target). Use PowerShell
storage cmdlets on Server Core or Disk Management on Desktop Experience.
Never select the OS volume. On Server Core use a domain-joined management
workstation with RSAT/GPMC to complete GUI policy configuration.

**Evidence:** TODO(Toni) — VirtualBox adapter settings, topology and guest
IP configuration.
