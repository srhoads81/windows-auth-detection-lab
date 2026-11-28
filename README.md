# Windows Authentication Detection Lab

A PowerShell SOC lab that flags repeated Windows logon failures followed by a success for the same account on the same computer. The project includes a synthetic dataset with three scenarios, so you can run it with Windows PowerShell and no VM.

Open PowerShell in the repository folder and run:

```powershell
.\Find-SuspiciousLogon.ps1
```

The sample is designed to produce one alert for `lab-user` on `LAB-PC01`, where five failures precede a successful logon.

See [the lab guide](LAB.md) for the expected results, CSV export, and triage exercise.

## Test results

### Default threshold of five failures

![PowerShell alert showing five failed logons followed by a success](screenshots/windows-auth-alert-sanitized.png)

The PowerShell detector generated one alert after five failed logons followed by a successful logon for `lab-user` on `LAB-PC01`. All six synthetic events shared the same source IP.

### Threshold raised to six failures

![PowerShell returning to the prompt without an alert at a threshold of six](screenshots/windows-auth-threshold-six-sanitized.png)

Raising the threshold to six produced zero alerts on the same dataset, as expected. The sequence contained only five failed logons before the successful logon.
