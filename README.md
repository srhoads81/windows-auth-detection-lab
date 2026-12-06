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

## SOC triage note

### What triggered the alert

The synthetic events show five failed logons for `lab-user` on `LAB-PC01`, followed by a successful logon one minute after the last failure. All six events recorded the same source IP, `192.0.2.12`.

### How I’d investigate

I’d identify the source first. For a public IP, I’d check its threat intelligence reputation. For an internal IP, I’d identify the device and compare it with the user’s normal login activity. This lab uses a [documentation IP address](https://www.rfc-editor.org/rfc/rfc5737.html).

I’d review what the account accessed after the successful logon, especially sensitive systems or activity outside the user’s normal pattern. If the evidence didn’t call for immediate containment, I’d contact the user through a known channel to verify the login.

### When I’d escalate

If the user denied the login or I found suspicious activity afterward, I’d preserve the relevant logs and escalate as a suspected account compromise. I’d disable the account if the response playbook authorized me to do so, or request containment from the team with that authority.

## Related project: live SIEM detection lab

This repo's PowerShell detector proves the detection logic against a synthetic dataset, with no VM required. The next step was building the same kind of detection against a real, live environment.

**[→ Splunk SIEM Lab](https://github.com/srhoads81/splunk-siem-lab)** — a standalone repo: a Hyper-V lab with a Splunk Enterprise server, a Windows Server 2022 target, and a Kali Linux attacker VM, where an automated SMB brute-force attack (via NetExec) generates real Windows Security events that a custom Splunk alert detects and correctly attributes to the attacking host.
