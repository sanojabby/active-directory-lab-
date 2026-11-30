# Step 7 — The January hire wave

![The provisioning script reporting six accounts created, then the whole hire wave as the directory holds it](../screenshots/07-hire-wave.png)

*Six accounts, three departments, one run. The table at the bottom is the directory's own answer,
re-read after the writes.*

## The input

`scripts/january-hires.csv`, six rows, one per new employee:

```csv
FirstName,LastName,Department,Title,Site,StartDate
Amina,Diallo,Finance,Accounts Payable Clerk,Brussels,2026-01-05
Pieter,Claes,Finance,Cost Accountant,Ghent,2026-01-05
Sophie,Dubois,Sales,Account Manager,Brussels,2026-01-06
Marco,Rossi,Sales,Inside Sales Representative,Brussels,2026-01-06
Lotte,Vermeulen,Operations,Production Planner,Ghent,2026-01-07
Noah,Peeters,IT,IT Support Apprentice,Ghent,2026-01-07
```

The columns are the ones a hiring manager actually sends: name, department, job title, site, start
date. Everything else — the logon name, the UPN, the OU, the group memberships — is derived.

## What the script derives

| Output | Rule |
| --- | --- |
| `SamAccountName` | first initial + surname, lower case (`adiallo`, `pclaes`, `npeeters`) |
| `UserPrincipalName` | `<sam>@contoso.com` |
| OU | `OU=<Department>,OU=Contoso Users,DC=contoso,DC=com` |
| Group | `GG-<Department>`, plus `GG-VPN` |
| Description | `Starts <date>` — the one place the start date survives |
| Password | a fixed initial password, forced to change at first sign-in |

The logon name rule is worth a sentence of its own: it is simple, it never collides in a company
this size, and it is predictable enough that the service desk can guess it correctly without
looking it up.

## Why the script refuses to touch existing accounts

```powershell
if (Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue) {
    Write-Warning ("{0} already exists, left untouched" -f $sam)
    continue
}
```

A re-run is a normal event: one row was wrong, the manager sent an update, someone pressed the
button twice. Silently resetting an existing user's password would lock them out mid-morning, so
the script skips and says so. Creating is safe to repeat; modifying is not.

## What the second table proves

The final `Get-ADUser` re-reads the directory rather than echoing the input. That distinction
matters: the first table says what the script *did*, the second says what the directory *holds* —
department, site, enabled state included. When the two disagree, the script is lying somewhere.

The same wave, seen the way the service desk sees it:

![The Finance OU selected in ADUC, showing its two hire-wave accounts](../screenshots/07-aduc-finance-ou.png)

*`Finance` selected in ADUC: the two new accounts on the right, the start date still in the
description, and no account left in the default `Users` container.*

## Lessons learned

- **Provision from a file the business already sends you.** A CSV from HR is a real workflow; a
  hand-typed list of `New-ADUser` commands is a demo.
- **Refuse to modify silently.** Create-if-absent is safe; overwrite-if-present destroys trust in
  the tool the first time it is run twice.
- **Check the directory, not the script's own log.** Re-reading the accounts is the only proof the
  writes landed where the design said.
- **Force a password change at first sign-in.** An initial password known to IT is a shared secret
  until the user replaces it.
