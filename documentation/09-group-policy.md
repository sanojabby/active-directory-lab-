# Step 9 — The two policies the audit actually asked for

![Group Policy Management with the Contoso Workstation Baseline GPO in the domain's object list](../screenshots/09-gpmc-objects.png)

*`Group Policy Objects` in `contoso.com`: the baseline the audit asked for, enabled, next to the two
defaults. The password policy behind it is not here — that lives on the domain object, which is the
distinction the next section is about.*

## Two different mechanisms, deliberately

| Requirement | Mechanism | Where it lives |
| --- | --- | --- |
| Passwords that cannot be guessed or kept forever | domain password policy | the domain object, one per domain |
| Screen that locks itself | Group Policy setting | a GPO linked to `OU=Contoso Workstations` |

They look similar in the portal and are not the same thing. Password and lockout settings are
**domain-wide and singular**: there is one effective policy for domain accounts, it lives on the
domain object, and fine-grained password policies are the exception mechanism for when you need a
second one. Everything else — the idle timeout, the notice at sign-in — is ordinary Group Policy
and can be scoped to an OU.

## The password policy

| Setting | Value | Reasoning |
| --- | --- | --- |
| Minimum length | 12 | long enough to matter, short enough that people do not write it on the monitor |
| Complexity | enabled | the baseline expectation |
| Maximum age | 90 days | audit requirement |
| Minimum age | 1 day | stops a user cycling through five passwords to get back to the old one |
| Lockout threshold | 5 attempts | catches guessing without locking people out on a mistyped password |
| Lockout duration | 15 minutes | long enough to make guessing pointless |
| Observation window | 15 minutes | the counter resets with the lockout |

```powershell
Set-ADDefaultDomainPasswordPolicy -Identity contoso.com -MinPasswordLength 12 `
    -ComplexityEnabled $true -MaxPasswordAge '90.00:00:00' -MinPasswordAge '1.00:00:00' `
    -LockoutThreshold 5 -LockoutDuration '00:15:00' -LockoutObservationWindow '00:15:00'
```

## The workstation baseline

A single GPO, `Contoso Workstation Baseline`, linked to `OU=Contoso Workstations`:

| Setting | Value | Effect on the user |
| --- | --- | --- |
| `InactivityTimeoutSecs` | 900 | the screen locks after 15 idle minutes |
| `LegalNoticeCaption` | Contoso Manufacturing Ltd | the title of the notice at sign-in |
| `LegalNoticeText` | Authorised users only. Activity on this device is logged. | the notice itself |

```powershell
$key = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
Set-GPRegistryValue -Name 'Contoso Workstation Baseline' -Key $key `
    -ValueName 'InactivityTimeoutSecs' -Type DWord -Value 900
New-GPLink -Name 'Contoso Workstation Baseline' -Target 'OU=Contoso Workstations,DC=contoso,DC=com'
```

The legal notice is not decoration: it is the cheapest visible proof that Group Policy reached the
machine. If the client shows the notice at sign-in, the GPO applied. If it does not, nothing in the
GPO applied, and the timeout is not working either.

## Why the GPO is linked to an OU and not to the domain

Linking at the domain root would apply the same settings to the domain controller. A 15-minute
idle lock on a server is usually harmless and occasionally infuriating — and it is exactly the kind
of "temporary" setting that outlives its reason. Scoping to the workstation OU keeps the servers
out of it, and moving a machine into that OU is the deliberate act of opting it in.

## Verification

![gpresult on the joined client, listing Contoso Workstation Baseline as applied](../screenshots/09-gpo-applied.png)

*The client's own report: the baseline GPO is in the applied list, and the policy came from the
controller at `10.0.1.11`.*

The link is confirmed from the directory, not from the console:

```powershell
Get-GPInheritance -Target 'OU=Contoso Workstations,DC=contoso,DC=com' |
    Select-Object -ExpandProperty GpoLinks
```

and on the client, after `gpupdate /force`, `gpresult /r` shows the GPO under *Applied Group Policy
Objects*. Both are in step 8 and step 11; the client-side proof is the one that counts.

## Lessons learned

- **Password policy is not Group Policy.** It lives on the domain object; setting it in a GPO does
  nothing for domain accounts.
- **Pick a visible setting as your canary.** The legal notice answers "did policy apply?" in one
  glance, without a single command.
- **Scope GPOs to OUs, not to the domain.** Servers and workstations do not want the same rules.
- **Lockout thresholds are a denial-of-service surface.** Five attempts with a 15-minute lockout is
  a reasonable balance; three attempts with an hour is a way to let anyone lock out the finance
  team during month-end.
