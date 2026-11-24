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
