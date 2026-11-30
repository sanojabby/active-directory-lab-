# Step 6 — Organisational units and groups

![Active Directory Users and Computers with Contoso Users expanded to its four departments](../screenshots/06-aduc-ou-structure.png)

*The structure as it appears in ADUC: nine OUs under `contoso.com`, `Contoso Users` expanded to the
four departments, and the descriptions the script writes. This is where an administrator checks the
structure, not in a command's output.*

## The structure

```
contoso.com
├── Contoso Users
│   ├── Finance
│   ├── Sales
│   ├── Operations
│   └── IT
├── Contoso Workstations
├── Contoso Servers
├── Contoso Groups
└── Contoso Service Accounts
```

and the groups, all global security groups, all in `OU=Contoso Groups`:

| Group | Purpose |
| --- | --- |
| `GG-Finance` | department membership, used for file and application access |
| `GG-Sales` | same, for sales |
| `GG-Operations` | same, for the plant |
| `GG-IT` | same, for IT |
| `GG-Helpdesk` | the group that receives delegated password resets in step 10 |
| `GG-VPN` | users allowed to connect remotely |

## Why users are split by department and computers are not

User accounts are grouped by department because that is what access is granted against, and
because a hire wave arrives one department at a time. Computer accounts are grouped by *kind* —
workstations, servers — because Group Policy is applied to computers by role, not by who uses them.
Splitting computers by department would mean a laptop that changes hands needs to be moved, and
nobody would remember to move it.

## Why a company root OU

`OU=Contoso` style nesting (here expressed as the `Contoso Users`/`Contoso Workstations` families)
gives one place to link company-wide policy and one place to delegate, without touching the
domain root. Linking policy at the domain root is possible; it is also how a single bad setting
takes down every machine at once.

## Why the script is idempotent

Every object is checked before it is created, and an existing object is reported rather than
modified:

```powershell
if (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -ErrorAction SilentlyContinue) {
    Write-Host ("exists  {0}" -f $dn)
}
else {
    New-ADOrganizationalUnit -Name $ou.Name -Path $ou.Parent ...
}
```

A structure script that fails on its second run is a script nobody runs again. This one can be run
after every rebuild, every mistake and every experiment, which is the only way a lab structure
stays true to its documentation.

## Lessons learned

- **Design for the hire wave, not for the org chart.** Departments are OU-shaped because people
  arrive in departments; computers are not, because they do not.
- **Groups carry access, OUs carry policy.** Confusing the two produces either policy that is
  impossible to target or access that is impossible to audit.
- **Idempotence is a feature.** The ability to re-run the structure script without thinking is what
  makes rebuilding the lab cheap.
- **Leave the default `Users` and `Computers` containers alone.** Moving the built-in accounts is a
  well-known way to break things; a new tree next to them is safer.
