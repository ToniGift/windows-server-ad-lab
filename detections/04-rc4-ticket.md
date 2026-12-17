# Kerberos RC4 service ticket request

## Purpose

Find successful RC4-HMAC service ticket events as a potential Kerberoasting
indicator. RC4 is not proof; AES tickets can also be abused.
**MITRE:** [T1558.003](https://attack.mitre.org/techniques/T1558/003/).
**Event ID:** 4769.

## KQL query

```kql
winlog.channel : "Security" and event.code : "4769" and
winlog.event_data.TicketEncryptionType : "0x17"
```

Inspect requester, service name, source and ticket count. Validate field
representation on your collector; 0x17 is RC4-HMAC. Baseline normal service
ticket volume and legacy service accounts.

## False positives

Legacy applications and services, misconfigured encryption support.
Modern updates may prevent RC4 issuance altogether.

## Test

First inspect ordinary 4769 events from normal domain activity. For
Kerberoasting simulation use only established publicly documented tools in
your isolated lab with your own authorization. Do not downgrade domain
encryption just to force a match. If no RC4 is observed, document the gap.
TODO(Toni): record actual encryption field and outcome.

Reference: [Microsoft event 4769](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4769).

