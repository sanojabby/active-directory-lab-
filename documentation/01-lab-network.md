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
| `win11-01` | `WIN11-01` | `lab` / `Lab@2026!` | automatic, no prompt |
| `win11-02` | `WIN11-02` | `lab` / `Lab@2026!` | automatic, no prompt |

![win11-01 after a cold boot, already signed in](../screenshots/01-win11-01-autologon.png)

*No sign-in prompt. `win11-01` boots from its own disk straight to the desktop, and the Start menu
names the account it signed in as: Lab User. The enrolment shortcuts from earlier work sit on this
desktop; the guest itself is stock.*

![win11-02 after a cold boot, already signed in](../screenshots/01-win11-02-autologon.png)

*The same cold boot on `win11-02`, which has nothing on its desktop yet, and the same result: no
prompt, signed in as Lab User.*

`lab` (display name *Lab User*) is a local administrator, and its password never expires:
`Set-LocalUser -Name lab -PasswordNeverExpires $true` together with
`net accounts /maxpwage:unlimited`. That is the local policy of a stand-alone guest; the domain
password policy from step 9 is untouched, and these machines never see it.

Autologon is the four values under `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon`:
`AutoAdminLogon=1`, `DefaultUserName=lab`, `DefaultDomainName=<hostname>` and `DefaultPassword`,
with `AutoLogonCount` deleted — that counter stops the automatic logon once it runs out, which
reads as "autologon worked yesterday" and then does not. The password sits in the registry in
plain text. On an isolated guest whose only network is NAT that is a trade I would take; I would
not make it on a domain machine.

## Rebuilding one of them

VirtualBox writes an answer file for every unattended install, and Windows 11 25H2 Setup did not
pick it up: the install ran interactively and stopped in OOBE at *"Let's set things up for your
work or school"*, which a keyboard cannot get past on this build. The answer file kept in this
repository is the one that was accepted — same account, same autologon, plus the disk wipe and a
`ComputerName` — and a copy of it sits beside the generated file in the VM folder too:

[`configuration/autounattend-win11-02.xml`](../configuration/autounattend-win11-02.xml)

Setup has to be handed that file explicitly rather than left to find it. Build a small ISO to carry
it:

```bash
mkdir -p /tmp/ua-iso
cp configuration/autounattend-win11-02.xml /tmp/ua-iso/
hdiutil makehybrid -o /tmp/ua.iso -iso -joliet -udf \
  -default-volume-name UNATTEND /tmp/ua-iso
VBoxManage storageattach "win11-02" --storagectl SATA --port 2 --device 0 \
  --type dvddrive --medium /tmp/ua.iso
```

The name on the media is part of the interface, not a detail: step 3 points at
`E:\autounattend-win11-02.xml`, so the file is copied under that name — renaming it to
`autounattend.xml` means changing the `/unattend:` path to match. `hdiutil` is the macOS tool;
`genisoimage` (or `mkisofs`) does the same job on Linux. Port 2 is the free DVD port on this
machine's four-port SATA controller, with the Windows media on port 1.

1. Boot the Windows 11 media, leaving the answer-file ISO attached.
2. *Install now → Repair your computer → Troubleshoot → Advanced options → Command Prompt*.
3. Run `setup.exe /unattend:E:\autounattend-win11-02.xml`, using the drive letter that ISO was
   given.

Two things cost time. The plain Windows ISO waits at *press any key to boot from CD*, and without
that keypress the VM fell through to the disk it already had; VirtualBox's generated ISO renames
that stub away, so its installer never asks. And `ComputerName` did not take — Windows named the
guest from the BIOS serial (`SANOVM003`) — so it was renamed afterwards with
`Rename-Computer -NewName WIN11-02 -Force`, keeping it equal to `DefaultDomainName`. That file is
written for `WIN11-02`; to rebuild `win11-01` with it, set `ComputerName` and `DefaultDomainName`
to `WIN11-01`, and rename the file — and the `/unattend:` path in step 3 — to match.

`win11-01` was not built with this file and does not need it. VirtualBox's own unattended engine
installed that guest, and what it wrote still sits beside the disk in `~/VirtualBox VMs/win11-01/`:
`Unattended-<uuid>-autounattend.xml`, whose `ComputerName` is `win11-01` and whose `AutoLogon` is
`lab`, a `VBOXPOST.CMD` it runs at first logon to install Guest Additions, and the `-aux-iso.viso`
that the setup accepted — the install `win11-02` did not get, hence its hand-written file. So
rebuilding `win11-01` is the ordinary path: make the VM, hand it the Windows media, run the
unattended install with the same `lab` account, and let it finish.

The mechanical difference is the controller. `win11-02` has four SATA ports; `win11-01` has two,
disk on port 0 and Guest Additions on port 1, so the `--port 2` line above is refused on it until
the controller is grown, which needs the VM powered off:

```bash
VBoxManage storagectl "win11-01" --name SATA --portcount 3
```

`--portcount 2` puts the controller back once the media is detached.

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
