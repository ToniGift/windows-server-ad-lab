# SOC report: Kerberos service ticket anomaly

## Summary

Incident ID, reporter, severity, affected host, detection source:
TODO(Toni). Review service account baseline, source, encryption and request volume. RC4 alone is not proof.

## Timeline

| UTC timestamp | Host | Event | Analyst observation |
| --- | --- | --- | --- |
| TODO(Toni) | TODO(Toni) | TODO(Toni) | TODO(Toni) |

## Queries

```kql
event.code : "4769" and winlog.event_data.TicketEncryptionType : "0x17"
```

Record data view, date range and supplemental correlation: TODO(Toni).

## Evidence

TODO(Toni) — sanitized screenshot, event IDs, source, account/SID, timestamp,
and evidence file references. Never invent results.

## MITRE mapping

T1558.003 (contextual). Confirm the mapping against observed behavior: TODO(Toni).

## Verdict

TODO(Toni) — true positive, benign positive, false positive or inconclusive,
with confidence and justification.

## Recommendations

TODO(Toni) — containment, verification, remediation, owner and follow-up
date, proportional to confirmed findings. Record whether action was simulated.

