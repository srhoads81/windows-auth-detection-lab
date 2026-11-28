# Windows Authentication Detection Lab

A PowerShell SOC lab that flags repeated Windows logon failures followed by a success for the same account on the same computer. The project includes a synthetic dataset with three scenarios, so you can run it with Windows PowerShell and no VM.

Open PowerShell in the repository folder and run:

```powershell
.\Find-SuspiciousLogon.ps1
```

The sample is designed to produce one alert for `lab-user` on `LAB-PC01`, where five failures precede a successful logon.

See [the lab guide](LAB.md) for the expected results, CSV export, and triage exercise.
