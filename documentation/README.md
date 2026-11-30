# Documentation index

One file per step, in the order the build happened. Every step has one full-screen capture taken
inside the lab and ends with **Lessons learned** — what surprised me and what I would change.

| # | Step | What it answers | State |
| --- | --- | --- | --- |
| 0 | [The scenario](00-scenario.md) | The company, the audit finding, and the requirements the build has to meet | done |
| 1 | [The lab: network and machines](01-lab-network.md) | Why two VMs, why an internal network, what each adapter is for, and the two throwaway Windows 11 guests | done |
| 2 | [Addressing the controller](02-controller-addressing.md) | Static IP and its own DNS before anything else is installed | done |
| 3 | [Installing AD DS and DNS](03-installing-roles.md) | The two roles, and what RSAT is doing in the same wizard | done |
| 4 | [Promoting a new forest](04-promoting-the-forest.md) | `contoso.com`, functional levels, DSRM, and the reboot that proves it | done |
| 5 | [Proving the controller is healthy](05-verifying-the-controller.md) | `dcdiag`, `repadmin`, and the DNS records that must exist | done |
| 6 | [Organisational units and groups](06-ou-and-group-design.md) | A structure that survives next year's reorganisation | done |
| 7 | [The January hire wave](07-bulk-provisioning.md) | Six accounts from one CSV, and the mistakes the script catches | done |
| 8 | [Joining the client](08-joining-the-client.md) | DNS on the client, the join, and what "Welcome to contoso.com" proves | done |
| 9 | [Group Policy that matters](09-group-policy.md) | Lock screen, password policy and drive mapping — and how to prove they applied | done |
| 10 | [Delegating password resets](10-delegating-helpdesk.md) | Helpdesk rights without domain admin | done |
| 11 | [End-to-end verification](11-end-to-end-verification.md) | Every success criterion from step 0, checked in one sitting | done |
| 12 | [Lessons learned](12-lessons-learned.md) | The whole lab condensed, including what it still does not cover | done |

## How to read this

If you are new to Active Directory, read 0 → 5 in order; that is the part that cannot be skipped.
Steps 6–10 are the part that turns a working domain controller into something an IT department can
actually run. Step 11 is the checklist I would hand to someone taking over the environment.

## The one-paragraph version

A Windows Server 2022 guest on an internal network becomes `contoso.com`'s only domain controller
and DNS server at `10.0.1.11`. A Windows 11 guest points its DNS at that address, joins the domain,
and authenticates with a domain account. The hire wave of six people is created from a CSV into
three organisational units. Group Policy applies a lock-screen timeout and a mapped drive; the
helpdesk group is delegated password resets and nothing else. Total build time from blank disks:
about four hours, most of it waiting for reboots.
