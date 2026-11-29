# Step 10 — Letting the helpdesk reset passwords without making them domain admins

![The delegated rights on the Contoso Users OU, and the group's membership](../screenshots/10-delegation.png)

*Two rights, both on user objects: change password and reset password. Nothing else.*

## The problem with the obvious answer

The obvious answer is to put the apprentice in Domain Admins. It works, it takes ten seconds, and it
gives a first-week employee the ability to change every group membership, every service account and
every domain controller setting in the company. The audit finding that started this project would
be worse afterwards, not better.

## What was granted

| Trustee | Scope | Right | Applies to |
| --- | --- | --- | --- |
| `GG-Helpdesk` | `OU=Contoso Users` and everything under it | Reset Password | user objects |
| `GG-Helpdesk` | same | Change Password | user objects |

```powershell
$target = 'OU=Contoso Users,DC=contoso,DC=com'
dsacls $target /I:S /G "CONTOSO\GG-Helpdesk:CA;Reset Password;user"
dsacls $target /I:S /G "CONTOSO\GG-Helpdesk:CA;Change Password;user"
```

`/I:S` is the important flag: the rights are inherited by every department OU created underneath.
A new department in March needs no new delegation — which is the difference between a permission
model and a pile of exceptions.

## Why two rights and not one

*Reset Password* is the administrative override — the helpdesk sets a new value without knowing the
old one. *Change Password* is the self-service path, where the old password is supplied. A service
desk needs the first; some tools use the second; granting both is what the delegation wizard does
when you choose "Reset user passwords and force password change at next logon".

Neither right permits reading the password, which is not stored in a readable form anyway, nor
joining groups, nor deleting the account.

## The verification

`dsacls` on the OU filtered to the group is the receipt:

```
CONTOSO\GG-Helpdesk    Change Password
CONTOSO\GG-Helpdesk    Reset Password
```

Two lines. If there were a third — *Write Members*, *Delete*, *Generic All* — the delegation would
be too broad, and the screenshot is the place to notice it.

## What "nothing else" means in practice

The member of `GG-Helpdesk` can reset the password of any user under `Contoso Users`, including
their own colleagues and their own manager. They cannot reset the domain Administrator's password —
that account lives in the default `Users` container, outside the delegated scope. That boundary was
not an accident: it is why the delegation was applied to a company OU instead of the domain root.

## Lessons learned

- **Delegate on an OU, not on the domain.** The blast radius is the design.
- **Inheritance is the point.** `/I:S` means the next department is covered without anyone
  remembering to cover it.
- **Least privilege is measurable.** Two lines in `dsacls` versus a blank cheque in Domain Admins;
  the audit can tell the difference.
- **The helpdesk needs to unlock accounts too**, which the same two rights cover — a locked account
  is unlocked by resetting the password, and that is the honest limitation of this delegation. A
  finer-grained "unlock only" right exists via the extended right, and is the next thing I would
  add.
