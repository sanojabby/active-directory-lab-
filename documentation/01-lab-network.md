# Step 1 — The lab network, and why it is not bridged

![Both network adapters on the domain controller, with the internal address and its own DNS](../screenshots/01-lab-network.png)

*The controller has two adapters: NAT for the internet, and an internal network that carries the domain.*

## The two adapters

The domain controller has two network cards, and the difference between them is the whole design.

**Adapter 1 — NAT.** This is the only way out of the Mac. A Windows Server evaluation install that
can never activate, patch or download anything is a bad habit, and the domain has no business
depending on the internet. NAT gives the guest an address in `10.0.2.0/24` and hides it behind the
host, which is exactly right for a machine whose real job is on the other card.

**Adapter 2 — internal network `az104-vnet`.** This network exists only inside VirtualBox. Nothing
on the home LAN can reach the domain, and the domain cannot see the home LAN. The controller holds
`10.0.1.11` here, and this is the address every other machine in the lab will be told about.

The output above is the proof from inside the guest: `Ethernet` (the NAT card) has the usual
`10.0.2.15` and a DNS server handed out by VirtualBox, while `Ethernet 2` (the internal card) has
the static lab address and points DNS at itself. Both cards are up, both are named, and the
distinction between them is what makes every later step reproducible.

## Why a bridged adapter would have been a mistake

Bridging puts the guest on the home network, which means the domain controller answers DNS and
LDAP on a network where nobody asked for it, competes with the router's DHCP, and becomes visible
to every phone and television in the house. A lab that changes the network it lives on is not a
lab. The internal network also makes the failure modes honest: if the internal address is wrong,
nothing resolves, and that is exactly the feedback a learner needs.

## The address plan

| Machine | Internal address | DNS | Notes |
| --- | --- | --- | --- |
| `server` (domain controller) | `10.0.1.11/24` static | `127.0.0.1` | registered in its own zone |
| `jabby` (client) | `10.0.1.20/24` static | `10.0.1.11` | set later, in step 8 |

The subnet is small on purpose. There is no router on `az104-vnet` and no DHCP server, because
VirtualBox's internal network does not provide one — a detail that costs an hour if you assume it
does (it cost me that hour in step 8).

## The two throwaway clients

Two more Windows 11 Pro guests, `win11-01` and `win11-02`, sit beside the domain for work that needs
a machine it is safe to ruin: trying a sign-in flow, watching what OOBE actually does, enrolling a
device. They are not domain members and carry no lab address — one NAT adapter each, so they reach
the internet and nothing else in the lab.

| Machine | Hostname | Account | Sign-in |
| --- | --- | --- | --- |
| `win11-01` | `win11-01` | `lab` / `Lab@2026!` | automatic, no prompt |
| `win11-02` | `WIN11-02` | `lab` / `Lab@2026!` | automatic, no prompt |

Both frames are cold boots with no Windows media attached.

![win11-01 after a cold boot, already signed in](../screenshots/01-win11-01-autologon.png)

*No prompt: `win11-01` is already signed in, and the Start menu names the account, Lab User. The
`enroll-*` shortcuts are left over from earlier work.*

![win11-02 after a cold boot, already signed in](../screenshots/01-win11-02-autologon.png)

*`win11-02` does the same, from an empty desktop.*

`lab` (Full Name *Lab User*) is a local, enabled account in *Administrators* on both guests, with
the no-expiry flag set (`Set-LocalUser -Name lab -PasswordNeverExpires $true`) and the policy under
it widened (`net accounts /maxpwage:unlimited`). That is what the guests report: `net user lab`
gives *Account expires Never* and *Password expires Never*, and `net accounts` gives *Maximum
password age: Unlimited*. It is the local policy of a stand-alone guest; the domain password policy
from step 9 is untouched, and these machines never see it.

Autologon is four values under `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon`, and
both guests report the same shape: `AutoAdminLogon=1`, `DefaultUserName=lab`, `DefaultDomainName`
set to `WIN11-01` or `WIN11-02`, and `DefaultPassword` holding the password in plain text at its
nine characters — with no `AutoLogonCount`, the counter that ends the automatic logon once it runs
out. On a guest whose only network is NAT that is a trade I would take, and would not make on a
domain machine.

![win11-01 account and autologon settings](../screenshots/01-win11-01-account-settings.png)

*`win11-01`: the account flags, the machine policy, and the Winlogon values, read on the guest.*

![win11-02 account and autologon settings](../screenshots/01-win11-02-account-settings.png)

*`win11-02` answers the same three commands — including the error that proves `AutoLogonCount` is
not there.*

## Rebuilding either one

VirtualBox writes an answer file for every unattended install, and Windows 11 25H2 Setup did not
pick it up: the install ran interactively and stopped in OOBE at *"Let's set things up for your
work or school"*, which a keyboard cannot get past on this build. The file that was accepted is
kept here — the same `lab` account and autologon as VirtualBox's own, plus a disk wipe and a
`ComputerName`:

[`configuration/autounattend-win11-02.xml`](../configuration/autounattend-win11-02.xml)

Setup has to be handed that file rather than left to find it, so build a small ISO to carry it:

```bash
mkdir -p /tmp/ua-iso
cp configuration/autounattend-win11-02.xml /tmp/ua-iso/
hdiutil makehybrid -o /tmp/ua.iso -iso -joliet -udf \
  -default-volume-name UNATTEND /tmp/ua-iso
VBoxManage storageattach "win11-02" --storagectl SATA --port 2 --device 0 \
  --type dvddrive --medium /tmp/ua.iso
```

`hdiutil` is the macOS tool; `genisoimage` (or `mkisofs`) does the same job on Linux. Port 2 is
free on `win11-02`, whose SATA controller has four. `win11-01` has two — disk on port 0, Guest
Additions on port 1 — so that attach is refused there until the controller is grown, with the VM
powered off; `--portcount 2` puts it back once the media is detached.

```bash
VBoxManage storagectl "win11-01" --name SATA --portcount 3
```

1. Boot the Windows 11 media, leaving the answer-file ISO attached.
2. *Install now → Repair your computer → Troubleshoot → Advanced options → Command Prompt*.
3. Run `setup.exe /unattend:E:\autounattend-win11-02.xml`, using the drive letter that ISO was
   given.

The media's file name is part of that command: step 3 points at
`E:\autounattend-win11-02.xml`, so the file is copied under that name, and renaming it to
`autounattend.xml` means changing the `/unattend:` path to match. For `win11-01`, set `ComputerName`
to `win11-01`, the name that guest reports, and rename both the file and the path.
`DefaultDomainName` has to match the computer name; the original guest recorded that value as
`WIN11-01`, and autologon does not care about the case.

Two things cost time. The plain Windows ISO waits at *press any key to boot from CD*, and without
that keypress the VM fell through to the disk it already had; VirtualBox's generated ISO renames
that stub away, so its installer never asks. And `ComputerName` did not take — Windows named the
guest from the BIOS serial (`SANOVM003`) — so it was renamed afterwards with
`Rename-Computer -NewName WIN11-02 -Force`, keeping it equal to `DefaultDomainName`.

`win11-01` never needed any of this: VirtualBox's own unattended install ran to the end, and its
answer file is still beside the disk in `~/VirtualBox VMs/win11-01/` —
`Unattended-<uuid>-autounattend.xml`, `ComputerName` `win11-01`, `AutoLogon` user `lab`. A rebuild
is that same ordinary path: create the VM, give it the Windows media, let the unattended install
run with the `lab` account.

## Lessons learned

- **Two adapters, two jobs.** One for the world, one for the domain. Mixing them — a single bridged
  card — is how labs end up with a domain controller answering on the home network.
- **An internal network has no DHCP.** Both machines need static addresses. Discovering this at the
  client (step 8) rather than at the controller (here) turned a five-minute step into a debugging
  session.
- **Address the controller before you promote it.** Promotion writes DNS records using whatever
  address the machine holds at that moment; get the address right first and the zone is right.
- **The NAT card registers itself in DNS too** unless you tell it not to. That caused a domain join
  failure two steps later, and it is written up in step 8.
- **A generated answer file is not a tested one.** The installer ignored the file VirtualBox wrote,
  and the only way I found that out was watching the install ask its own questions. Passing the file
  explicitly with `/unattend:` is what removed the doubt.
