# Account lockout

## Purpose

Identify locked domain accounts for investigation; lockout alone is not an
attack. **MITRE:** [T1110](https://attack.mitre.org/techniques/T1110/)
(contextual), potentially [T1531](https://attack.mitre.org/techniques/T1531/)
if malicious denial of access is established. **Event ID:** 4740.

## KQL query

```kql
winlog.channel : "Security" and event.code : "4740"
```

Review TargetUserName and CallerComputerName and nearby failures.

## False positives

Repeated mistypes, expired service credentials, cached credentials.

## Test

In the isolated lab manually use a disposable account and fail authentication
until the configured threshold is reached; inspect 4740 and unlock that
account via ADUC or `Unlock-ADAccount`. Never use an administrator account.
TODO(Toni): screenshot actual event and account state.

