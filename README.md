# Active Directory lab — giving a small manufacturer a real identity backbone

**A Windows Server 2022 domain controller, built and verified in VirtualBox, for a company that had
been running eighty laptops on local accounts.**

This repository is the working record of that build: the scenario it answers, the network and the
two virtual machines, the forest and the DNS zone, the hire-wave provisioning script, the Group
Policy that finally made the laptops behave the same way, and the delegation that lets a helpdesk
reset a password without becoming a domain admin. Every step has one full-screen capture taken
inside the lab, and every step ends with what it taught me.

The short version of the outcome:

| Layer | Result |
| --- | --- |
| Forest | `contoso.com`, single domain controller on the Windows Server VM at `10.0.1.11` |
| DNS | AD-integrated forward and reverse zones, forwarding to the internet |
| Identity | one account per employee, created from a CSV in one run |
| Client | `jabby` (Windows 11 Pro) joined to the domain, Group Policy applied |
| Policy | password, lock-screen and drive-mapping settings applied centrally |
| Delegation | helpdesk group can reset passwords, nothing more |

**Read the build in order: [documentation/README.md](documentation/README.md).**
If you only read one page, read [the lessons learned](documentation/12-lessons-learned.md).

## The scenario in one paragraph

Contoso Manufacturing has 88 staff, two sites, and two people in IT. Every laptop has a local
account, everyone knows the shared local administrator password, files live on a NAS mapped by IP
address, and the only DNS server is the ISP router. An audit in December asked one question the
company could not answer: *who can still log in to what?* In January six new employees join. This
lab builds the piece that was missing — a domain controller with its own DNS — and proves it by
joining a real client, provisioning all six hires from one file, applying policy, and delegating
password resets.

## The lab itself

| Machine | Role | Operating system | Network |
| --- | --- | --- | --- |
| `server` | domain controller, DNS | Windows Server 2022 (64-bit), 8 GB | `10.0.1.11` on internal network `az104-vnet`, NAT for updates |
| `jabby` | client workstation | Windows 11 Pro (64-bit), 4 GB | `10.0.1.20` on `az104-vnet`, DNS `10.0.1.11` |
| host | hypervisor | macOS, Oracle VirtualBox 7.2 | — |

Both machines are VirtualBox guests on one Mac. The internal network keeps the lab off the home
LAN; the NAT adapter exists only so Windows Update and the evaluation licence can reach Microsoft.

## What is in here

| Path | What it holds |
| --- | --- |
| [`documentation/`](documentation/README.md) | One file per step, in build order, each with a screenshot and a **Lessons learned** section |
| [`screenshots/`](screenshots/) | Uncropped full-screen captures from the guests, covering every step |
| [`scripts/`](scripts/) | The provisioning and verification scripts used in the build |
| [`configuration/`](configuration/) | The unattended answer file for the throwaway Windows 11 guest that needed one (step 1) |
| [`documentation/00-scenario.md`](documentation/00-scenario.md) | The business scenario, requirements and success criteria |
| [`documentation/appendix-original-readme.md`](documentation/appendix-original-readme.md) | The first version of this README, kept unchanged |

## Honest status

The forest, DNS, users, policy, delegation and the joined client are all built and verified; the
captures in `screenshots/` are from the running machines, not mock-ups. What is *not* here: a
second domain controller, a file server, certificate services and any Azure or hybrid identity.
[The last page of the documentation](documentation/12-lessons-learned.md#what-this-lab-still-does-not-cover)
lists those deliberately, with what each one would add.
