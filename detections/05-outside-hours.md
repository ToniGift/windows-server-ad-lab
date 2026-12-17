# Logon outside working hours

## Purpose

Identify successful interactive or remote interactive logons outside a
defined schedule. **MITRE:** [T1078](https://attack.mitre.org/techniques/T1078/)
(contextual). **Event ID:** 4624.

## KQL query

For a baseline of 08:00–18:00 UTC every day:

```kql
winlog.channel : "Security" and event.code : "4624" and
winlog.event_data.LogonType : ("2" or "10") and
(@timestamp >= now/d and @timestamp < now/d+8h or
 @timestamp >= now/d+18h and @timestamp < now/d+1d or
 @timestamp >= now/d-1d+18h and @timestamp < now/d)
```

This covers the current UTC day and previous evening for delayed ingestion;
set a narrow rule lookback. Confirm Kibana time zone and date math behavior.
For local working hours, use a timezone-aware scheduled query or runtime
hour field, accounting for weekends/DST; this example deliberately uses UTC.
DC-only collection does not see normal CLIENT01 interactive logons: add the
client System policy to test this detection.

## False positives

On-call work, maintenance, remote administrators, time zone mistakes.

## Test

Sign in as a fake account on the monitored client outside the configured
window, or temporarily adjust the rule window (not the guest clock).
TODO(Toni): capture actual timestamp, local offset and rule result.

