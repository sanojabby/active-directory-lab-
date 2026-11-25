# Step 4 — Promoting the first domain controller

![The Windows sign-in screen showing CONTOSO\Administrator](../screenshots/04-forest-signin.png)

*The last proof of promotion is the cheapest one: the logon screen asks for a domain account.*

## What was built

A **new forest**, not a new domain in an existing one, and not a domain controller joining someone
else's forest:

| Setting | Value |
| --- | --- |
| Deployment operation | Add a new forest |
| Root domain name | `contoso.com` |
| NetBIOS name | `CONTOSO` |
| Forest and domain functional level | Windows Server 2016 |
| DNS server | enabled, zone created during promotion |
| Global catalog | enabled (mandatory on the first DC) |
| DSRM password | set, and written down somewhere that is not this repository |

## Why a new forest

The company has no directory. Starting a second forest later, or joining a parent company's forest,
are different projects with different costs. A single-domain forest is the smallest thing that
answers the audit question — *who can authenticate, and where?* — and it is what a two-person IT
department would actually deploy.

## Why the functional level is 2016 and not 2022

The forest was created while the only server is 2022, so 2022 is technically possible. 2016 is the
safer floor: it keeps a future second controller viable on older hardware, and none of the 2022-only
features matter for this lab. Raising it later is a one-way door, so it is the wrong thing to do
casually.

## What promotion actually changes

The operation is not a service install. It converts the machine's local SAM into an Active
Directory database, creates the `SYSVOL` and `NTDS` shares, registers the domain's SRV records in
the DNS zone, enables the domain firewall rules, and reboots. After the reboot, the machine has no
local accounts in the usual sense: `Administrator` is now the domain Administrator, and that is
why the sign-in screen says `CONTOSO\Administrator` instead of a bare username.

That single change on the logon screen is the most reliable "did it work?" test, and it is the one
captured above. It costs nothing, needs no tooling, and cannot be faked by a machine that merely
has the roles installed.

## The unattended alternative

Promotion can be scripted:

```powershell
Install-ADDSForest -DomainName contoso.com -DomainNetbiosName CONTOSO `
    -ForestMode Win2016 -DomainMode Win2016 `
    -InstallDns -SafeModeAdministratorPassword (Read-Host -AsSecureString) -Force
```

The GUI wizard and the cmdlet do the same work. The cmdlet is what I would use in production
because it leaves a record of the parameters; the wizard is what I used here because the
screenshots are the deliverable.

## Lessons learned

- **The logon screen is the test.** If it offers `CONTOSO\Administrator`, the forest exists. If it
  offers a local account, promotion did not complete, no matter what Server Manager says.
- **Write the DSRM password down.** It is the only credential that can restore the directory
  database, and it is not the domain Administrator password.
- **Promotion reboots without asking.** Anything unsaved in the session is gone; run it last.
- **Functional levels are one-way.** 2016 was chosen deliberately; 2022 would have been just as
  easy and harder to undo.
