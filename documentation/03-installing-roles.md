# Step 3 — Installing AD DS and DNS

![The three features and their install state: AD DS, DNS and the RSAT tools all Installed](../screenshots/03-roles-installed.png)

*Installing a role is not the same as configuring it. All three show "Installed" here, and the
domain still does not exist until step 4.*

## What was installed

| Feature | What it provides |
| --- | --- |
| `AD-Domain-Services` | the directory service binaries and the promotion wizard |
| `DNS` | an authoritative DNS server, which Active Directory will use as its locator service |
| `RSAT-AD-Tools` | Active Directory Users and Computers, Sites and Services, `dsacls`, the AD PowerShell module |

Installing AD DS does **not** create a domain. It copies the binaries and adds the promotion entry
point to Server Manager. Until that wizard runs, the machine is a member server with some extra
files on disk — a distinction that confuses people who expect the install to *do* something.

## Why DNS is installed in the same pass

Active Directory cannot work without DNS. Clients find domain controllers by querying SRV records
under `_ldap._tcp.dc._msdcs.<domain>`, and a domain controller that cannot answer those queries is
invisible even when it is running perfectly. Installing DNS alongside AD DS, then letting promotion
create the zone, keeps the two in step.

The alternative — install DNS later, or reuse the router's DNS — produces a domain that works on
the machine that built it and nowhere else.

## Why RSAT is installed on the server

Not because the server needs the GUI tools, but because the *documentation* does. Every screenshot
in this repository that shows Active Directory Users and Computers, `dsacls` output, or the AD
PowerShell module depends on these tools existing. On a production member server you would install
RSAT on an admin workstation instead; here the controller is also the workstation.

## Verification

`Get-WindowsFeature` shows all three as `Installed`. That answers "did the binaries arrive?", not
"is there a domain?" — the next step is what answers that.

## Lessons learned

- **A role is not a configuration.** `Install-WindowsFeature AD-Domain-Services` leaves you with a
  member server. The domain appears only after `Install-ADDSForest`.
- **DNS is not optional and not separate.** Plan the zone before promotion; promotion will offer to
  create it, and saying yes is almost always right.
- **Install the management tools where you will take screenshots.** RSAT on the controller made
  every later step verifiable from one console.
- **Check the feature state, not the wizard.** A wizard that was closed halfway leaves a role
  installed and unconfigured, which looks identical to a finished job until something asks for a
  domain.
