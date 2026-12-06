# SIEM Home Lab: Detecting SMB Brute-Force Attacks with Splunk

A self-built detection lab simulating a credential brute-force attack against a Windows Server host, with centralized logging and alerting in Splunk Enterprise.

## Summary

I built this lab to practice both sides of a security incident: generating a realistic attack, then detecting it through log analysis and a correlation-based alert. The goal was a working, end-to-end pipeline — attack, log generation, ingestion, detection logic, and a fired alert with correct attribution — not just a lab that's "set up."

**Result:** an automated SMB brute-force attack against a Windows Server target was detected by a custom Splunk alert that correctly identified the targeted account and the attacker's source IP address.

## Environment

| Component | Details |
|---|---|
| Hypervisor | Hyper-V on Windows 10 Pro (host: i7-6600U, 20 GB RAM) |
| SIEM | Splunk Enterprise 10.6.2.5, Ubuntu Server VM (`siem-splunk`, 192.168.50.10) |
| Target | Windows Server 2022 (Desktop Experience), VM `win-target`, 192.168.50.20 |
| Attacker | Kali Linux 2026.3, VM `kali`, 192.168.50.30 |
| Network | Isolated Hyper-V virtual switch (NATLab), NAT'd for internet access, no inbound exposure |
| Log shipping | Splunk Universal Forwarder on `win-target`, forwarding Security/System/Application logs to `siem-splunk:9997` |

All three VMs sit on a private virtual switch with no inbound exposure to the host network or the internet. The attack is entirely contained within the lab.

## Attack Scenario

The scenario simulates an external attacker who has already identified a host and is attempting credential access via SMB — a common early-stage technique (MITRE ATT&CK T1110, Brute Force).

**1. Reconnaissance.** An `nmap` service scan against the target identified open and filtered ports:

```
nmap -sV -p- 192.168.50.20
```

This showed SMB (445) and RDP (3389) present but filtered by the Windows Firewall by default — a realistic starting state. For the purposes of this lab, I enabled the File and Printer Sharing firewall rule group on the target to expose SMB, giving the attacker a path in while leaving RDP closed. A dedicated local account (`labtest`) was created on the target specifically to be attacked, rather than using a real administrative account.

**2. Credential attack.** I first attempted the brute force with Hydra, the most commonly referenced tool for this, but its SMB module failed against Windows Server 2022 — a known limitation, since Hydra's SMB implementation predates modern SMB2/3 negotiation. I switched to **NetExec (nxc)**, the actively maintained successor to CrackMapExec, which handles modern SMB/NTLM correctly:

```
nxc smb 192.168.50.20 -u labtest -p passwords.txt
```

This ran a wordlist of passwords against the `labtest` account over SMB, producing a mix of failed authentication attempts followed by one success — a realistic attack pattern rather than a single manual guess.

**3. Logging.** Each failed attempt generated a Windows Security Event ID **4625** (failed logon) on the target, and the successful attempt generated Event ID **4624**. The Splunk Universal Forwarder shipped these in near real time to the `wineventlog` index on the Splunk server.

![Windows Event Viewer showing failed logon events on the target](screenshots/01-event-viewer-4625.png)

![Raw forwarded events visible in Splunk search](screenshots/02-splunk-raw-events.png)

## Detection Logic

The detection rule is a scheduled Splunk search/alert: **"Possible brute force — repeated failed logons."**

```spl
index=wineventlog EventCode=4625
| eval target_user=mvindex(Account_Name,-1)
| stats count by target_user, Source_Network_Address
| where count >= 5
```

**What it does:** it looks for Windows failed-logon events (4625), groups them by target account and source IP, and flags any combination with 5 or more failures inside the search window.

**A detail worth calling out:** Windows 4625 events populate `Account_Name` as a multivalued field — it carries both a background computer-account value (`-`) and the actual username that failed to authenticate. A naive `stats count by Account_Name` splits these into separate, misleading buckets. The `eval target_user=mvindex(Account_Name,-1)` line pulls just the last value, which is the real attempted username, so the count accurately reflects attempts against a single account rather than being diluted or duplicated by the placeholder value. I found this by comparing a simple grouped search against the alert's actual output and noticing an unexplained `-` bucket with the same count as the real account — worth checking for in any detection built on this event type.

The alert runs on a 5-minute schedule, matching a 5-minute lookback window, so there's no coverage gap between runs.

![Splunk alert's saved search and schedule](screenshots/03-splunk-alert-logic.png)

## Results

Running the NetExec attack produced 8 failed logon attempts against `labtest` within the alert's search window. The scheduled alert correctly fired on its next cycle:

![Triggered alert firing in Splunk](screenshots/04-triggered-alerts.png)

The alert's result set correctly isolated the attack: the targeted account, the attacker's actual source IP, and a count exceeding the threshold — not just "something happened," but a specific, attributable event.

![Detection result: target account, source IP, and count](screenshots/05-detection-result.png)

| Field | Value |
|---|---|
| target_user | `labtest` |
| Source_Network_Address | `192.168.50.30` (the Kali attacker VM) |
| count | `8` |

## What I Learned

- **Tool choice matters as much as technique.** Hydra is the textbook brute-force tool, but it doesn't reliably handle modern Windows SMB. Recognizing that and switching to NetExec, rather than forcing a broken tool to work, is itself a useful diagnostic skill.
- **Multivalued fields are a common trap in Windows event parsing.** A detection rule that looks correct on paper can silently undercount or misattribute if it doesn't account for how a given event ID structures its fields. Validating a detection by comparing it against a simpler manual query caught this before it became a false negative.
- **Scheduling and lookback windows have to match.** An alert can have perfectly correct logic and still never fire if its schedule doesn't align with when the data it's searching for actually lands.

## Next Steps

- Add a detection for RDP-targeted attacks once that service is deliberately exposed in a future test.
- Build a Splunk dashboard summarizing failed-logon trends across accounts and source IPs.
- Add response/playbook documentation (what a SOC analyst would do once this alert fires).

---

*Lab built and documented by Steve Rhoads as part of ongoing hands-on security training. Certifications: CompTIA Security+, CySA+, PenTest+, Network+, A+; (ISC)² SSCP.*
