# Repeated failed logons followed by success

## Purpose

Spot three or more failures followed by successful authentication from the
same source within five minutes. May indicate brute force or password spraying.
**MITRE:** [T1110](https://attack.mitre.org/techniques/T1110/),
[T1110.003](https://attack.mitre.org/techniques/T1110/003/).
**Event IDs:** 4625, 4624.

## KQL query

```kql
winlog.channel : "Security" and event.code : ("4625" or "4624")
and winlog.event_data.IpAddress : * and not winlog.event_data.IpAddress : ("-" or "::1" or "127.0.0.1")
```

Use KQL in Discover to examine candidates. For automated ordered matching use
an EQL rule, keyed on source IP and host. This detects a minimum of three
failures, not necessarily consecutive, followed by success.

```eql
sequence by host.name, winlog.event_data.IpAddress with maxspan=5m
  [any where event.code == "4625" and winlog.event_data.IpAddress != null and
    not winlog.event_data.IpAddress in ("-", "::1", "127.0.0.1")]
  [any where event.code == "4625"]
  [any where event.code == "4625"]
  [any where event.code == "4624"]
```

Also create a threshold rule with KQL restricted to 4625, group by
`winlog.event_data.IpAddress`, threshold 3 in five minutes; use user
cardinality for spray triage if supported. Source addresses can be missing
or normalized differently. A shared IP is not proof of the same identity.

## False positives

Mistyped credentials, stale saved credentials, shared terminals, service
retries, NAT.

## Test

Use script 20 and manually perform three wrong-password attempts then correct
authentication from the lab client. Check the actual network logon fields
and compare event timestamps. IP-based SMB authentication generally uses
NTLMv2; Kerberos failures may instead appear as 4771. Do not weaken policy. For actual password spraying simulations use
only established publicly documented tools with your authorization in the
isolated lab. TODO(Toni): capture matches or document why no sequence matched.
