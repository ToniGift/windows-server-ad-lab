# Elastic integration

All installation and ingestion evidence: TODO(Toni). This design uses a
self-managed single-node Elastic Stack on Ubuntu, not an external SaaS service.
Use a release supported by both Ubuntu and Server 2022 and keep Elasticsearch,
Kibana, Fleet Server and Elastic Agent on a compatible version.

## 1. Prepare the collector

Install Ubuntu Server LTS on ELASTIC01. Configure its labnet NIC with
192.168.10.20/24, no gateway; use an additional temporary NAT adapter for
downloads, then remove it. On DC01 create a DNS A record:

```powershell
Add-DnsServerResourceRecordA -ZoneName lab.local -Name elastic01 -IPv4Address 192.168.10.20
```

Check forward resolution from DC01 with `Resolve-DnsName elastic01.lab.local`.
Install Elasticsearch and Kibana from the official Debian packages, following
the matching release [installation guide][install]. Configure Elasticsearch
for single-node discovery and bind to the lab address, retaining TLS and
authentication. Bind Kibana to the lab address with HTTPS. Use a certificate
whose SAN includes elastic01.lab.local; deploy its public CA to the Windows
Trusted Root store. Keep private keys offline and never commit them.

Start Elasticsearch and Kibana using systemd:

```bash
sudo systemctl enable --now elasticsearch
sudo systemctl enable --now kibana
sudo systemctl status elasticsearch kibana
```

Use the official enrollment steps for Kibana; reset generated credentials
using the documented Elasticsearch reset-password tool if required. Store
credentials securely outside this repository. Open only required lab network
ports: 5601 for Kibana, 8220 for Fleet, 9200 for Elasticsearch. Restrict them
to labnet sources using the Ubuntu firewall. Never expose them to the host LAN.

## 2. Configure Fleet

1. Open Kibana at `https://elastic01.lab.local:5601` from the client.
2. Open Management > Fleet > Settings. Set Fleet Server URL to
   `https://elastic01.lab.local:8220` and Elasticsearch output to
   `https://elastic01.lab.local:9200`. Supply the CA as instructed in the
   [secure Fleet guide][fleet].
3. In Fleet > Agents, add a Fleet Server on Ubuntu using the wizard's
   production TLS option, with the appropriate server certificate and CA
   files. Run the generated Linux install command on Ubuntu; do not save
   the service token in a script, screenshot or shell history.
4. Verify Fleet Server is Healthy. Allow time for packages to download
   while NAT is temporarily available on Ubuntu; remove NAT afterward.
   For fully offline operation use Elastic's documented air-gapped registry
   configuration.

## 3. Create a DC agent policy

1. In Fleet > Agent policies, create `Lab DC01`.
2. Add **System** integration: enable Windows Security, System and
   Application event log collection as required. Security events typically
   land in `logs-system.security-*`.
3. Add **Windows** integration for optional additional Windows channels
   (for example PowerShell Operational). Do not duplicate Security channel
   input already supplied by System. Enable channels on Windows first.
4. Add **Elastic Defend** only using a compatible license/package and policy.
   On the lab DC start with Detect-only settings to avoid interference
   with benign testing. It produces endpoint telemetry; it does not replace
   Security log ingestion. Check resource overhead and exclusions.
5. In Fleet > Add agent choose the DC policy and Windows. Download the
   matching signed Windows Agent archive from Elastic, transfer and extract
   to DC01. In elevated Windows PowerShell, run the generated command,
   including CA path, with placeholders replaced interactively:

   ```powershell
   .\elastic-agent.exe install --url=https://elastic01.lab.local:8220 --enrollment-token=<TOKEN> --certificate-authorities=C:\LabCA\ca.crt
   ```

   The angle-bracket placeholder is not executable. Use the actual wizard
   command with your private token; do not commit it. Do not use
   `--insecure`. Verify connectivity with `Test-NetConnection` to ports
   8220 and 9200, and check `Get-Service ElasticAgent`.

## 4. Validate data and field mappings

Run security script 10 on DC01 before generating benign events. For durable
audit configuration, mirror its subcategories in a dedicated GPO linked to
the Domain Controllers OU, under Computer Configuration > Policies > Windows
Settings > Security Settings > Advanced Audit Policy Configuration; ensure
subcategory override is enabled and check auditpol after gpupdate. In Event
Viewer open Windows Logs > Security; compare event IDs and time with Kibana
Discover, data view `logs-system.security-*,logs-windows.*`.

```kql
host.name : "DC01" and winlog.channel : "Security" and event.code : "4624"
```

Adjust host name if it is fully qualified or case differs. Sort by
`@timestamp` and inspect actual documents for `event.code`,
`winlog.event_data.IpAddress`, `winlog.event_data.TargetUserName`,
`winlog.event_data.TargetSid`, `winlog.event_data.MemberSid`, and
`winlog.event_data.TicketEncryptionType`. Check timestamp timezone and
ingestion delay. DC-only collection misses workstation-only logons; if
needed enroll CLIENT01 with a separate System-only policy.

If events exist locally but not in Kibana, check agent status, channel
permissions, integration dataset status, Fleet connectivity, TLS trust and
time range. No claimed event count or screenshot: TODO(Toni).

## References

- [Installation][install]
- [Fleet TLS setup][fleet]
- [System integration](https://www.elastic.co/docs/reference/integrations/system)
- [Windows integration](https://www.elastic.co/docs/reference/integrations/windows)
- [Elastic Defend](https://www.elastic.co/docs/solutions/security/configure-elastic-defend)

[install]: https://www.elastic.co/docs/deploy-manage/deploy/self-managed/installing-elasticsearch
[fleet]: https://www.elastic.co/docs/reference/fleet/secure-connections
