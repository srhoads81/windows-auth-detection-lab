# Windows authentication detection lab

This starter project models Windows Security events 4625 (failed logon) and 4624 (successful logon) with a synthetic CSV. Open PowerShell in the extracted repository folder and run:

```powershell
.\Find-SuspiciousLogon.ps1
```

The detector looks for five failures within ten minutes before a success for the same account and computer. Each success resets the sequence. Source IPs are included as context when provided, and the rule can combine failures from different source IPs.

| Account | Scenario | Expected alerts |
| --- | --- | ---: |
| analyst | A typo followed by a success | 0 |
| svc-backup | Five failures with no success | 0 |
| lab-user | Five failures followed by a success | 1 |

To export the evidence for the sample alert:

```powershell
.\Find-SuspiciousLogon.ps1 | Export-Csv -Path .\alerts.csv -NoTypeInformation
```

Try a threshold of six with `-FailureThreshold 6`. The sample should produce zero alerts.

## Triage exercise

Check whether the failed and successful events have matching source IPs. Consider benign explanations such as a stale saved password or repeated typos. On a real system, review logon type, source host, and activity after the success before deciding whether to escalate. Document your observations and what evidence would change your assessment.

This version reads the synthetic CSV format. A follow-up can add Windows Security log ingestion and validate field mapping against real events.
