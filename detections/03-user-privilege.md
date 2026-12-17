# New account followed by group membership

## Purpose

Detect an account created and then granted elevated membership.
**MITRE:** [T1136.002](https://attack.mitre.org/techniques/T1136/002/),
[T1098](https://attack.mitre.org/techniques/T1098/).
**Event IDs:** 4720, 4728, 4732, 4756.

## KQL query

```kql
winlog.channel : "Security" and
(event.code : "4720" or
 (event.code : ("4728" or "4732" or "4756") and
  winlog.event_data.TargetUserName : ("Domain Admins" or "Enterprise Admins" or
    "Administrators" or "Schema Admins" or "IT-Admins")))
```

IT-Admins is a lab proxy with share permissions, not domain privilege.
In real deployments validate names and privileged group SIDs including
localized names and nested groups. KQL is only a candidate filter.
Correlate created account SID to membership MemberSid, within 15 minutes:

```eql
sequence with maxspan=15m
  [any where event.code == "4720"] by winlog.event_data.TargetSid
  [any where event.code in ("4728", "4732", "4756") and
    winlog.event_data.TargetUserName in ("Domain Admins", "Enterprise Admins",
      "Administrators", "Schema Admins", "IT-Admins")] by winlog.event_data.MemberSid
```

## False positives

Approved provisioning, service account creation, legitimate IT role changes.

## Test

Run script 20; it creates and temporarily adds a fake user to IT-Admins,
then removes and deletes it. Do not grant domain admin rights for testing.
TODO(Toni): validate SID correlation and capture the actual event sequence.

