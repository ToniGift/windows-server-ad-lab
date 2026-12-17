# Security audit log cleared

## Purpose

Detect Security log clearing as potential defense evasion.
**MITRE:** [T1070.001](https://attack.mitre.org/techniques/T1070/001/).
**Event ID:** 1102.

## KQL query

```kql
winlog.channel : "Security" and event.code : "1102"
```

Review the subject account, host, timing, preceding policy changes and ingestion
gaps. Preserve the collector copy.

## False positives

Authorized maintenance or disposable VM reset.

## Test

Do not clear logs during routine testing. After exporting evidence, if you
explicitly choose to validate this in a disposable isolated snapshot, use
Event Viewer to clear only the Security log with the save option; verify
the new 1102 is collected before restoring the snapshot. Otherwise record
the rule as untested. TODO(Toni): capture actual event or deferred test.

