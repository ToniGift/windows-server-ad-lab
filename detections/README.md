# Detection catalogue

In Elastic Security, create custom query rules with the KQL filters below.
Use `logs-system.security-*` (add other validated Security-log data streams
if needed). Test in Discover first, then set interval 1 minute and lookback
sufficient for your measured ingestion delay.

KQL filters individual events: it cannot establish ordering, count or group
across documents. Use the supplemental EQL rules for ordered correlations
and threshold rules for counts. Validate event field mappings against real
documents; no detection has been run. All results are TODO(Toni).

- [Repeated failed logons then success](01-failures-then-success.md)
- [Account lockout](02-account-lockout.md)
- [New user then privileged group](03-user-privilege.md)
- [RC4 service ticket](04-rc4-ticket.md)
- [Outside working hours](05-outside-hours.md)
- [Audit log cleared](06-audit-cleared.md)

See [Elastic EQL rules](https://www.elastic.co/docs/solutions/security/detect-and-alert/eql)
and [MITRE ATT&CK](https://attack.mitre.org/).

Only simulate password spraying or Kerberoasting with established, publicly
documented tools inside the isolated lab under your own authorization.
No exploit or credential-theft steps, commands, or payloads are provided.

