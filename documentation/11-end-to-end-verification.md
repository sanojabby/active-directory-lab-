# Step 11 — End-to-end verification

![Domain roots, computer count, user count and the three GPOs, read from the directory](../screenshots/11-verification.png)

*One screen, read from the directory rather than from the wizard that built it.*

## The success criteria, checked one by one

Step 0 listed seven things that would make the project finished. Each is now answered by a command
whose output is in this repository.

| # | Criterion | Where it is proven |
| --- | --- | --- |
| 1 | `dcdiag` reports every core test passing | [step 5](05-verifying-the-controller.md) — connectivity, replication, netlogons, advertising |
| 2 | The zone resolves the controller by name | [step 5](05-verifying-the-controller.md) and this page |
| 3 | Six hire accounts exist in the right OUs | this page: `Users under Contoso Users: 6` |
| 4 | The client is joined and authenticates against the domain | [step 8](08-joining-the-client.md): `PartOfDomain: True`, `nltest` finds the DC |
| 5 | Policy is applied on the client | [step 9](09-group-policy.md): `gpresult` lists *Contoso Workstation Baseline* |
| 6 | The helpdesk can reset passwords and nothing else | [step 10](10-delegating-helpdesk.md): two `dsacls` lines |
| 7 | Every step has one full-screen capture | `screenshots/`, one per page |

## The summary above

```powershell
Get-ADDomain | Format-List DNSRoot,DomainMode,DistinguishedName
(Get-ADComputer -Filter *).Count
(Get-ADUser -Filter * -SearchBase 'OU=Contoso Users,DC=contoso,DC=com').Count
Get-GPO -All | Format-Table DisplayName,ModificationTime -AutoSize
```

The numbers are the story:

- **`DNSRoot: contoso.com`, `DomainMode: Windows2016Domain`** — the forest is the one the plan called
  for.
- **Two computers** — the controller and `JABBY`. A second row is the difference between "a domain
  exists" and "a device uses it".
- **Six users** — the January hire wave, in three department OUs.
- **Three GPOs** — two defaults plus `Contoso Workstation Baseline`, linked to the workstation OU.

## The check I would run weekly

`scripts/Test-ContosoAD.ps1` wraps the same questions in one command: domain facts, replication
summary, the three DNS records a client needs, account counts by department and the four fast
`dcdiag` tests. It is read-only by design, so it can be scheduled without risk.

```powershell
./scripts/Test-ContosoAD.ps1
```

The DNS test (`dcdiag /test:dns`) is deliberately excluded: behind VirtualBox NAT it waits on
forwarder probes that never answer, and a health check that hangs is not a health check.

## What is still true about the environment

- One domain controller. Every verification above passes *because* there is only one; add a second
  and `repadmin` starts meaning something.
- One client machine. The GPO is proven on one Windows 11 Pro machine, not across a fleet.
- No file server and no DHCP — the NAS and the router are still doing those jobs, as they were
  before the project started.

Those are the boundaries of what this lab claims, and they are the first three items on the
[next-steps list](12-lessons-learned.md#the-steps-that-would-make-this-a-complete-skill-set).

## Lessons learned

- **Read the directory, not the console.** Every number above comes from `Get-AD*`, not from a
  script's own log.
- **A count is a strong test.** "Six users" fails loudly if a hire was created in the wrong OU,
  disabled, or skipped.
- **Different layers, different answers.** Port 445 open, DNS resolvable, Kerberos working, GPO
  applied — four separate checks, and passing one says nothing about the next.
- **A health check must finish.** Excluding the one test that hangs is part of writing it.
